part of '../leaderboard_page.dart';

extension _LeaderboardHeader on LeaderboardPageState {
  Widget _buildHeader() {
    return Column(
      children: [
        const Icon(
          Icons.emoji_events_rounded,
          size: 48,
          color: Color(0xFFD6B46A),
        ),
        const SizedBox(height: 8),
        Text(
          AppLocalizations.of(context).topPlayers,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          AppLocalizations.of(context).topPlayersDescription,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: Colors.white.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }
}
