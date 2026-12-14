import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/rush_move_request.dart';

class RushSessionStorage {
  const RushSessionStorage();

  static const _storage = FlutterSecureStorage();

  String _key(String ownerKey) =>
      'checkrix_rush_session_$ownerKey';

  Future<String?> read(String ownerKey) =>
      _storage.read(key: _key(ownerKey));

  Future<void> save(
    String ownerKey,
    String sessionId,
  ) =>
      _storage.write(
        key: _key(ownerKey),
        value: sessionId,
      );

  String _pendingKey(String ownerKey) =>
      '${_key(ownerKey)}_pending';

  Future<void> savePending(
    String ownerKey,
    String sessionId,
    RushMoveRequest request,
  ) =>
      _storage.write(
        key: _pendingKey(ownerKey),
        value: jsonEncode({
          'sessionId': sessionId,
          ...request.toJson(),
        }),
      );

  Future<RushMoveRequest?> readPending(
    String ownerKey,
    String sessionId,
  ) async {
    final raw = await _storage.read(
      key: _pendingKey(ownerKey),
    );

    if (raw == null) return null;

    final json = jsonDecode(raw) as Map<String, dynamic>;

    if (json['sessionId'] != sessionId) {
      await clearPending(ownerKey);
      return null;
    }

    return RushMoveRequest(
      operationId: json['operationId'] as String,
      puzzleId: json['puzzleId'] as int,
      version: json['version'] as int,
      move: json['move'] as String,
    );
  }

  Future<void> clearPending(String ownerKey) =>
      _storage.delete(key: _pendingKey(ownerKey));

  Future<void> clear(String ownerKey) async {
    await clearPending(ownerKey);
    await _storage.delete(key: _key(ownerKey));
  }
}