part of '../leaderboard_page.dart';

extension _LeaderboardCurrentUser on LeaderboardPageState {
  Widget _buildCurrentUserCard(LeaderboardPeriod leaderboard) {
    final entry = leaderboard.currentUser;

    if (entry == null) {
      return const SizedBox.shrink();
    }

    // Kullanıcı zaten ilk 10 sıralama içerisinde bulunuyorsa
    // kişisel sıralama kartını tekrar gösterme.
    final isAlreadyInList = leaderboard.rankings.any(
      (item) => item.publicId == entry.publicId,
    );

    if (isAlreadyInList) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF354A39),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD6B46A), width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD6B46A).withValues(alpha: 0.15),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.person_pin_circle_rounded,
            color: Color(0xFFD6B46A),
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context).yourRanking,
                  style: const TextStyle(
                    color: Color(0xFFD6B46A),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _displayUsername(entry.username),
                  softWrap: true,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppFormatters.formatNumbersInText(
                    AppLocalizations.of(context)
                        .yourSolvedPuzzleCount(entry.solvedCount),
                    [entry.solvedCount],
                    Localizations.localeOf(context),
                  ),
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '#${AppFormatters.integer(entry.rank, Localizations.localeOf(context))}',
                  style: const TextStyle(
                    color: Color(0xFFD6B46A),
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  AppFormatters.formatNumbersInText(
                    AppLocalizations.of(context)
                        .pointsValue(entry.totalScore.round()),
                    [entry.totalScore.round()],
                    Localizations.localeOf(context),
                  ),
                  style: const TextStyle(
                    color: Color(0xFFB7D7A8),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
