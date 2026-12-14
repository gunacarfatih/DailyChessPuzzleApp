import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/practice_action_request.dart';
import '../models/practice_enums.dart';
import '../models/practice_start_request.dart';

class PracticeRecoveryRecord {
  const PracticeRecoveryRecord({
    this.sessionId,
    this.startRequest,
    this.pendingAction,
  });

  final String? sessionId;
  final PracticeStartRequest? startRequest;
  final PracticeActionRequest? pendingAction;

  Map<String, dynamic> toJson() => {
        'sessionId': sessionId,
        'startRequest': startRequest?.toJson(),
        'pendingAction': pendingAction?.toJson(),
      };

  factory PracticeRecoveryRecord.fromJson(
    Map<String, dynamic> json,
  ) {
    final start = json['startRequest'];
    final pending = json['pendingAction'];

    return PracticeRecoveryRecord(
      sessionId: json['sessionId'] as String?,
      startRequest: start == null
          ? null
          : PracticeStartRequest(
              difficulty: start['difficulty'] == null
                  ? null
                  : PracticeDifficulty.fromJson(
                      start['difficulty'],
                    ),
              themes: List<String>.from(
                start['themes'] as List,
              ),
            ),
      pendingAction: pending == null
          ? null
          : PracticeActionRequest.fromJson(
              Map<String, dynamic>.from(pending as Map),
            ),
    );
  }
}

class PracticeSessionStorage {
  const PracticeSessionStorage();

  static const _storage = FlutterSecureStorage();

  String _key(String ownerKey) =>
      'checkrix_practice_recovery_$ownerKey';

  Future<PracticeRecoveryRecord?> read(
    String ownerKey,
  ) async {
    final raw = await _storage.read(
      key: _key(ownerKey),
    );

    if (raw == null) return null;

    return PracticeRecoveryRecord.fromJson(
      Map<String, dynamic>.from(jsonDecode(raw) as Map),
    );
  }

  Future<void> save(
    String ownerKey,
    PracticeRecoveryRecord record,
  ) =>
      _storage.write(
        key: _key(ownerKey),
        value: jsonEncode(record.toJson()),
      );

  Future<void> clear(String ownerKey) =>
      _storage.delete(key: _key(ownerKey));
}