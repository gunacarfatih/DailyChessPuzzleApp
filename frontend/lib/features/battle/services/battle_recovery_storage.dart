import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/battle_recovery_record.dart';

class BattleRecoveryStorage {
  const BattleRecoveryStorage({
    this._storage = const FlutterSecureStorage(),
  });

  final FlutterSecureStorage _storage;

  String _key(String ownerKey) {
    if (ownerKey.trim().isEmpty) {
      throw ArgumentError.value(ownerKey, 'ownerKey');
    }

    return 'checkrix_battle_recovery_$ownerKey';
  }

  Future<BattleRecoveryRecord?> read(String ownerKey) async {
    final raw = await _storage.read(key: _key(ownerKey));

    if (raw == null) {
      return null;
    }

    final decoded = jsonDecode(raw);

    if (decoded is! Map) {
      throw const FormatException('Invalid Battle recovery record');
    }

    return BattleRecoveryRecord.fromJson(Map<String, dynamic>.from(decoded));
  }

  Future<void> save(String ownerKey, BattleRecoveryRecord record) {
    return _storage.write(
      key: _key(ownerKey),
      value: jsonEncode(record.toJson()),
    );
  }

  Future<void> clear(String ownerKey) {
    return _storage.delete(key: _key(ownerKey));
  }
}
