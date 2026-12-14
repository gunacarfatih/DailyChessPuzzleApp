import 'dart:async';

import 'package:flutter/material.dart';

import '../models/battle.dart';
import '../services/battle_api_service.dart';

class BattleInvitationsPage extends StatefulWidget {
  const BattleInvitationsPage({super.key});

  @override
  State<BattleInvitationsPage> createState() => _BattleInvitationsPageState();
}

class _BattleInvitationsPageState extends State<BattleInvitationsPage> {
  final _api = BattleApiService();

  List<BattleInvitation> _incoming = [];
  List<BattleInvitation> _outgoing = [];

  bool _busy = false;
  String? _error;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();

    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        _load();
      }
    });
  }

  Future<void> _load() async {
    if (_busy || !_api.isCurrentSession) return;

    setState(() => _busy = true);

    try {
      await _refresh();
    } catch (error) {
      if (mounted && _api.isCurrentSession) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _refresh() async {
    final responses = await Future.wait([
      _api.getIncomingInvitations(),
      _api.getOutgoingInvitations(),
    ]);

    if (!mounted || !_api.isCurrentSession) return;

    if (responses.any(
      (response) => !response.success || response.data == null,
    )) {
      throw StateError('BATTLE_INVITATIONS_FAILED');
    }

    setState(() {
      _incoming = responses[0].data!;
      _outgoing = responses[1].data!;
      _error = null;
    });
  }

  Future<void> _respond(BattleInvitation invitation, String action) async {
    if (_busy || !_api.isCurrentSession) return;

    setState(() => _busy = true);

    try {
      final response = switch (action) {
        'accept' => await _api.acceptInvitation(
          invitationId: invitation.invitationId,
        ),
        'reject' => await _api.rejectInvitation(
          invitationId: invitation.invitationId,
        ),
        _ => await _api.cancelInvitation(invitationId: invitation.invitationId),
      };

      if (!mounted || !_api.isCurrentSession) return;

      if (!response.success) {
        throw StateError(response.errorCode ?? 'BATTLE_INVITATION_FAILED');
      }

      if (action == 'accept') {
        Navigator.of(context).pop(true);
        return;
      }

      await _refresh();
    } catch (error) {
      if (mounted && _api.isCurrentSession) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Battle davetleri'),
        actions: [
          IconButton(
            onPressed: _busy ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_busy) const LinearProgressIndicator(),

          if (_error != null) Text(_error!),

          Text('Gelen davetler', style: Theme.of(context).textTheme.titleLarge),

          if (_incoming.isEmpty) const Text('Gelen davet bulunmuyor.'),

          for (final invitation in _incoming) _tile(invitation, incoming: true),

          const Divider(),

          Text(
            'Gönderilen davetler',
            style: Theme.of(context).textTheme.titleLarge,
          ),

          if (_outgoing.isEmpty) const Text('Gönderilen davet bulunmuyor.'),

          for (final invitation in _outgoing)
            _tile(invitation, incoming: false),
        ],
      ),
    );
  }

  Widget _tile(BattleInvitation invitation, {required bool incoming}) {
    final expired = !invitation.expiresAtUtc.isAfter(DateTime.now().toUtc());

    final enabled = !_busy && invitation.isPending && !expired;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              incoming
                  ? invitation.senderPublicId ?? 'Rakip'
                  : invitation.recipientPublicId ?? 'Rakip',
            ),
            Text(
              '${invitation.durationSeconds ~/ 60} dakika | '
              '${invitation.matchType.name}',
            ),
            Wrap(
              spacing: 8,
              children: [
                if (incoming) ...[
                  FilledButton(
                    onPressed: enabled
                        ? () => _respond(invitation, 'accept')
                        : null,
                    child: const Text('Kabul et'),
                  ),
                  OutlinedButton(
                    onPressed: enabled
                        ? () => _respond(invitation, 'reject')
                        : null,
                    child: const Text('Reddet'),
                  ),
                ] else
                  OutlinedButton(
                    onPressed: enabled
                        ? () => _respond(invitation, 'cancel')
                        : null,
                    child: const Text('İptal et'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
