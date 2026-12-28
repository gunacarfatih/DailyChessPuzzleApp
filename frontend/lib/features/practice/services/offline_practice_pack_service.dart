import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dartchess/dartchess.dart';

import '../../../core/constants/api_constants.dart';
import '../models/offline_practice_pack.dart';
import '../models/offline_practice_puzzle.dart';
import '../repositories/offline_practice_repository.dart';

class OfflinePracticePackService {
  OfflinePracticePackService(this.repository, {Uri? catalogOrigin})
    : _origin = catalogOrigin ?? Uri.parse(ApiConstants.baseUrl);
  final OfflinePracticeRepository repository;
  final Uri _origin;

  Uri _url(String path) {
    if (_origin.scheme != 'https' ||
        _origin.host.isEmpty ||
        _origin.userInfo.isNotEmpty) {
      throw ArgumentError('HTTPS pack origin required');
    }
    return _origin.resolve('/api/offline-practice/$path');
  }

  Future<Uint8List> _fetch(
    Uri uri,
    int limit, {
    void Function(int received, int total)? onProgress,
  }) async {
    if (uri.scheme != 'https' ||
        uri.host != _origin.host ||
        uri.port != _origin.port ||
        uri.userInfo.isNotEmpty) {
      throw ArgumentError('Untrusted pack origin');
    }
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 60),
        followRedirects: false,
      ),
    );
    try {
      final response = await dio.get<ResponseBody>(
        uri.toString(),
        options: Options(responseType: ResponseType.stream),
      );
      final builder = BytesBuilder(copy: false);
      await for (final chunk in response.data!.stream) {
        if (builder.length + chunk.length > limit) {
          throw const FormatException('Download size exceeds limit');
        }
        builder.add(chunk);
        onProgress?.call(builder.length, limit);
      }
      return builder.takeBytes();
    } finally {
      dio.close(force: true);
    }
  }

  Future<List<OfflinePracticePack>> catalog() async {
    final data = await _fetch(_url('catalog'), 512000);
    final json = jsonDecode(utf8.decode(data)) as Map<String, dynamic>;
    if (json['format'] != 'checkrix-offline-catalog-v2') {
      throw const FormatException('Invalid catalog');
    }
    final items = json['packs'] as List;
    if (items.length > 200) {
      throw const FormatException('Catalog too large');
    }
    final packs = items
        .map(
          (item) => OfflinePracticePack.catalog(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList(growable: false);
    if (packs.map((p) => p.id).toSet().length != packs.length) {
      throw const FormatException('Duplicate catalog pack');
    }
    return packs;
  }

  Future<int> install(
    OfflinePracticePack pack, {
    void Function(int received, int total)? onProgress,
  }) async {
    final bytes = await _fetch(
      _url('packs/${pack.id}/${pack.version}'),
      pack.sizeBytes,
      onProgress: onProgress,
    );
    if (bytes.length != pack.sizeBytes ||
        sha256.convert(bytes).toString() != pack.sha256) {
      throw const FormatException('Pack checksum mismatch');
    }
    final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    if (json['format'] != 'checkrix-offline-v2' ||
        json['id'] != pack.id ||
        json['version'] != pack.version) {
      throw const FormatException('Pack identity mismatch');
    }
    final puzzles = _parse(json['puzzles'] as List);
    await repository.installPack(pack, puzzles);
    return puzzles.length;
  }

  List<OfflinePracticePuzzle> _parse(List items) {
    if (items.isEmpty || items.length > 5000) {
      throw const FormatException('Invalid pack size');
    }
    final ids = <int>{};
    final puzzles = <OfflinePracticePuzzle>[];
    for (final raw in items) {
      final item = raw as Map<String, dynamic>;
      final id = item['puzzleId'] as int;
      if (id < 1000000000 || id > 2147483647 || !ids.add(id)) {
        throw const FormatException('Invalid offline puzzle namespace');
      }
      final puzzle = OfflinePracticePuzzle(
        puzzleId: id,
        fen: item['fen'] as String,
        rating: item['rating'] as int,
        moves: List<String>.from(item['moves'] as List),
        themes: List<String>.from(item['themes'] as List),
        downloadedAtUtc: DateTime.now().toUtc(),
      );
      Position position = Chess.fromSetup(Setup.parseFen(puzzle.fen));
      for (final uci in puzzle.moves) {
        final move = NormalMove.fromUci(uci);
        if (!position.isLegal(move)) {
          throw const FormatException('Illegal pack move');
        }
        position = position.play(move);
      }
      puzzles.add(puzzle);
    }
    return puzzles;
  }

  // Existing test/import API. The application uses only the catalog route.
  Future<int> importPack(String content) async {
    if (content.length > 5000000) {
      throw const FormatException('Pack too large');
    }
    final json = jsonDecode(content) as Map<String, dynamic>;
    if (json['format'] != 'checkrix-offline-v1') {
      throw const FormatException('Invalid pack format');
    }
    final puzzles = _parse(json['puzzles'] as List);
    await repository.savePuzzles(puzzles);
    return puzzles.length;
  }

  Future<int> download(Uri uri) async =>
      importPack(utf8.decode(await _fetch(uri, 5000000)));
}
