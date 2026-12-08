part of '../leaderboard_page.dart';

extension _LeaderboardPodium on LeaderboardPageState {
  Widget _buildPodium(LeaderboardPeriod leaderboard) {
    final entries = leaderboard.rankings;

    if (entries.isEmpty) {
      return const SizedBox.shrink();
    }

    final first = entries.where((e) => e.rank == 1).firstOrNull;
    final second = entries.where((e) => e.rank == 2).firstOrNull;
    final third = entries.where((e) => e.rank == 3).firstOrNull;

    if (MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(13) >= 19.5) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (first != null)
            _buildPodiumItem(first, 1, leaderboard.currentUser),
          if (second != null) ...[
            const SizedBox(height: 16),
            _buildPodiumItem(second, 2, leaderboard.currentUser),
          ],
          if (third != null) ...[
            const SizedBox(height: 16),
            _buildPodiumItem(third, 3, leaderboard.currentUser),
          ],
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: second == null
              ? const SizedBox.shrink()
              : _buildPodiumItem(second, 2, leaderboard.currentUser),
        ),
        Expanded(
          child: first == null
              ? const SizedBox.shrink()
              : _buildPodiumItem(first, 1, leaderboard.currentUser),
        ),
        Expanded(
          child: third == null
              ? const SizedBox.shrink()
              : _buildPodiumItem(third, 3, leaderboard.currentUser),
        ),
      ],
    );
  }

  Widget _buildPodiumItem(
    LeaderboardEntry entry,
    int position,
    LeaderboardEntry? currentUser,
  ) {
    final isFirst = position == 1;

    final isCurrentUser = currentUser?.publicId == entry.publicId;

    final Color medalColor;

    switch (position) {
      case 1:
        medalColor = const Color(0xFFFFD700);
        break;
      case 2:
        medalColor = const Color(0xFFC0C0C0);
        break;
      default:
        medalColor = const Color(0xFFCD7F32);
    }

    final height = isFirst ? 150.0 : 125.0;

    return Column(
      children: [
        Icon(
          Icons.emoji_events_rounded,
          size: isFirst ? 38 : 30,
          color: medalColor,
        ),
        const SizedBox(height: 5),
        CircleAvatar(
          radius: isFirst ? 27 : 23,
          backgroundColor: medalColor,
          child: Icon(
            Icons.person,
            color: const Color(0xFF17251E),
            size: isFirst ? 30 : 25,
          ),
        ),
        const SizedBox(height: 7),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            runSpacing: 3,
            children: [
              Text(
                _displayUsername(entry.username),
                softWrap: true,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: isFirst ? 11 : 10,
                  fontWeight: FontWeight.bold,
                  color: isCurrentUser ? const Color(0xFFD6B46A) : Colors.white,
                ),
              ),
              if (isCurrentUser)
                Text(
                  AppLocalizations.of(context).youBadge,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFD6B46A),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          AppFormatters.formatNumbersInText(
            AppLocalizations.of(context).puzzleCount(entry.solvedCount),
            [entry.solvedCount],
            Localizations.localeOf(context),
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 10, color: Colors.white70),
        ),
        const SizedBox(height: 3),
        Text(
          AppFormatters.formatNumbersInText(
            AppLocalizations.of(context).pointsValue(entry.totalScore.round()),
            [entry.totalScore.round()],
            Localizations.localeOf(context),
          ),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: isFirst ? 13 : 11,
            fontWeight: FontWeight.bold,
            color: const Color(0xFFB7D7A8),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: height,
          decoration: BoxDecoration(
            color: isCurrentUser
                ? const Color(0xFF354A39)
                : const Color(0xFF1B2923),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            border: Border.all(
              color: isCurrentUser
                  ? const Color(0xFFD6B46A)
                  : medalColor.withValues(alpha: 0.4),
              width: isCurrentUser ? 2 : 1,
            ),
          ),
          child: Center(
            child: Text(
              '#$position',
              style: TextStyle(
                fontSize: isFirst ? 26 : 21,
                fontWeight: FontWeight.bold,
                color: medalColor,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
