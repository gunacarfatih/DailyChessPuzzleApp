import 'package:flutter/material.dart';

import '../../messaging/models/message.dart';
import '../models/battle.dart';
import '../screens/battle_page.dart';
import 'battle_labels.dart';

class BattleMessageCard extends StatelessWidget {
  const BattleMessageCard({super.key, required this.message});

  final Message message;

  @override
  Widget build(BuildContext context) {
    final labels = BattleLabels.of(context);

    try {
      final payload = message.systemPayload;

      if (payload == null) {
        return Text(labels.invalidMessage);
      }

      switch (message.type.name) {
        case 'battleInvite':
          final invite = BattleInvitationMessagePayload.fromJson(payload);

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.emoji_events_outlined, size: 32),
              const SizedBox(height: 8),
              Text(
                labels.invitation,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text('${invite.durationSeconds ~/ 60} min'),
              Text(labels.matchType(invite.matchType.name)),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => _openBattle(context),
                child: Text(labels.openBattle),
              ),
            ],
          );

        case 'battleResult':
          final result = BattleResultMessagePayload.fromJson(payload);

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.emoji_events_outlined, size: 32),
              const SizedBox(height: 8),
              Text(
                labels.result,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                '${result.playerAScore.toStringAsFixed(0)}'
                ' - '
                '${result.playerBScore.toStringAsFixed(0)}',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Text(labels.matchType(result.matchType.name)),
              Text(
                'Elo: ${_signed(result.playerARatingChange)}'
                ' / ${_signed(result.playerBRatingChange)}',
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => _openBattle(context),
                child: Text(labels.openBattle),
              ),
            ],
          );

        default:
          return Text(labels.invalidMessage);
      }
    } catch (_) {
      return Text(labels.invalidMessage);
    }
  }

  String _signed(int value) => value > 0 ? '+$value' : '$value';

  Future<void> _openBattle(BuildContext context) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const BattlePage()));
  }
}
