import 'dart:convert';

class OfflinePracticePack {
  OfflinePracticePack({
    required this.id,
    required this.version,
    required Map<String, String> names,
    required this.count,
    this.sizeBytes = 0,
    this.sha256 = '',
  }) : names = Map.unmodifiable(names) {
    if (!RegExp(r'^[a-z0-9][a-z0-9-]{0,63}$').hasMatch(id) ||
        version < 1 ||
        count < 1 ||
        count > 5000 ||
        !languages.every((l) => (names[l] ?? '').trim().isNotEmpty)) {
      throw const FormatException('Invalid pack metadata');
    }
  }

  static const languages = ['tr', 'en', 'de', 'fr', 'es'];
  final String id;
  final int version, count, sizeBytes;
  final String sha256;
  final Map<String, String> names;
  String name(String locale) => names[locale] ?? names['en']!;

  factory OfflinePracticePack.catalog(Map<String, dynamic> json) {
    final result = OfflinePracticePack(
      id: json['id'] as String,
      version: json['version'] as int,
      names: Map<String, String>.from(json['names'] as Map),
      count: json['count'] as int,
      sizeBytes: json['sizeBytes'] as int,
      sha256: json['sha256'] as String,
    );
    if (result.id == 'legacy-starter' ||
        result.sizeBytes < 1 ||
        result.sizeBytes > 5000000 ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(result.sha256)) {
      throw const FormatException('Invalid catalog entry');
    }
    return result;
  }

  factory OfflinePracticePack.installed(Map<String, Object?> row) =>
      OfflinePracticePack(
        id: row['pack_id'] as String,
        version: row['version'] as int,
        names: Map<String, String>.from(
          jsonDecode(row['names'] as String) as Map,
        ),
        count: row['puzzle_count'] as int,
      );
}
