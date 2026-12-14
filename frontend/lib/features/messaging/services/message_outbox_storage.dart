import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/messaging_json.dart';
import '../models/pending_message.dart';

class MessageOutboxStorage {
  const MessageOutboxStorage();

  static const _storage = FlutterSecureStorage();

  String _key(String ownerKey) => 'checkrix_message_outbox_$ownerKey';

  Future<List<PendingMessage>> read(String ownerKey) async {
    final raw = await _storage.read(key: _key(ownerKey));

    if (raw == null) return const [];

    return messagingList(jsonDecode(raw), PendingMessage.fromJson);
  }

  Future<void> save(String ownerKey, List<PendingMessage> messages) async {
    if (messages.isEmpty) {
      await clear(ownerKey);
      return;
    }

    await _storage.write(
      key: _key(ownerKey),
      value: jsonEncode(messages.map((message) => message.toJson()).toList()),
    );
  }

  Future<void> clear(String ownerKey) => _storage.delete(key: _key(ownerKey));
}
