import 'package:flutter/material.dart';

import '../../friendship/models/social_user.dart';
import '../../friendship/models/social_target_request.dart';
import '../models/battle.dart';
import '../services/battle_api_service.dart';

Future<void> showBattleInviteDialog(
  BuildContext context,
  SocialUser user, {
  String? conversationId,
  String? rematchOfId,
}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _BattleInviteDialog(
      user: user,
      conversationId: conversationId,
      rematchOfId: rematchOfId,
    ),
  );
}

class _BattleInviteDialog extends StatefulWidget {
  const _BattleInviteDialog({
    required this.user,
    this.conversationId,
    this.rematchOfId,
  });

  final SocialUser user;
  final String? conversationId;
  final String? rematchOfId;

  @override
  State<_BattleInviteDialog> createState() => _BattleInviteDialogState();
}

class _BattleInviteDialogState extends State<_BattleInviteDialog> {
  final _api = BattleApiService();

  int _duration = 180;
  bool _ranked = false;
  bool _busy = false;
  String? _error;

  Future<void> _send() async {
    if (_busy || !_api.isCurrentSession) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final user = widget.user;

      final response = await _api.sendInvitation(
        request: BattleInvitationRequest(
          target: SocialTargetRequest.fromUser(user),
          username: user.username,
          publicId: user.publicId,
          durationSeconds: _duration,
          matchType: _ranked
              ? BattleMatchType.rankedFriendly
              : BattleMatchType.friendly,
          conversationId: widget.conversationId,
          rematchOfId: widget.rematchOfId,
        ),
      );

      if (!mounted || !_api.isCurrentSession) return;

      if (!response.success || response.data == null) {
        setState(() {
          _error = response.errorCode ?? 'Davet gönderilemedi.';
        });
        return;
      }

      final messenger = ScaffoldMessenger.of(context);

      Navigator.of(context).pop();

      messenger.showSnackBar(
        const SnackBar(content: Text('Battle daveti gönderildi.')),
      );
    } catch (_) {
      if (mounted && _api.isCurrentSession) {
        setState(() {
          _error = 'Davet gönderilemedi. Tekrar deneyin.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(
          widget.rematchOfId == null ? 'Battle daveti' : 'Rövanş daveti',
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.user.username),
              const SizedBox(height: 16),
              const Text('Karşılaşma süresi'),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 180, label: Text('3 dakika')),
                  ButtonSegment(value: 300, label: Text('5 dakika')),
                ],
                selected: {_duration},
                onSelectionChanged: _busy
                    ? null
                    : (values) {
                        setState(() {
                          _duration = values.first;
                        });
                      },
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Dereceli karşılaşma'),
                subtitle: const Text('Karşılaşma Elo puanını etkiler.'),
                value: _ranked,
                onChanged: _busy
                    ? null
                    : (value) {
                        setState(() => _ranked = value);
                      },
              ),
              if (_busy) const LinearProgressIndicator(),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: _busy ? null : _send,
            child: const Text('Davet gönder'),
          ),
        ],
      ),
    );
  }
}
