part of '../leaderboard_page.dart';

extension _LeaderboardRankings on LeaderboardPageState {
  Widget _buildRankingList(LeaderboardPeriod leaderboard) {
    // Podyumda gösterilecek her derece için bir temsilci seçilir.
    final podiumRepresentatives = <LeaderboardEntry>[];

    for (int rank = 1; rank <= 3; rank++) {
      final representative = leaderboard.rankings
          .where((entry) => entry.rank == rank)
          .firstOrNull;

      if (representative != null) {
        podiumRepresentatives.add(representative);
      }
    }

    // Podyum temsilcilerinin PublicId değerleri alınır.
    final podiumPublicIds = podiumRepresentatives
        .map((entry) => entry.publicId)
        .toSet();

    // Yalnızca podyum temsilcileri listeden çıkarılır.
    // Aynı dereceyi paylaşan diğer kullanıcılar listede kalır.
    final entries = leaderboard.rankings
        .where((entry) => !podiumPublicIds.contains(entry.publicId))
        .toList();

    if (entries.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context).otherRankings,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        ...entries.map(
          (entry) => _buildRankingTile(entry, leaderboard.currentUser),
        ),
      ],
    );
  }

  Widget _buildRankingTile(
    LeaderboardEntry entry,
    LeaderboardEntry? currentUser,
  ) {
    final isCurrentUser = currentUser?.publicId == entry.publicId;

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? const Color(0xFF354A39)
            : const Color(0xFF1B2923),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCurrentUser ? const Color(0xFFD6B46A) : Colors.white10,
          width: isCurrentUser ? 2 : 1,
        ),
        boxShadow: isCurrentUser
            ? [
                BoxShadow(
                  color: const Color(0xFFD6B46A).withValues(alpha: 0.15),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : [],
      ),
      child: Row(
        children: [
          SizedBox(
            width: MediaQuery.textScalerOf(context)
                .scale(34)
                .clamp(34.0, 68.0)
                .toDouble(),
            child: Text(
              '#${AppFormatters.integer(entry.rank, Localizations.localeOf(context))}',
              style: TextStyle(
                fontSize: isCurrentUser ? 16 : 14,
                fontWeight: FontWeight.bold,
                color: const Color(0xFFD6B46A),
              ),
            ),
          ),
          CircleAvatar(
            radius: 17,
            backgroundColor: isCurrentUser
                ? const Color(0xFFD6B46A)
                : const Color(0xFF304438),
            child: Icon(
              Icons.person,
              size: 19,
              color: isCurrentUser
                  ? const Color(0xFF192820)
                  : const Color(0xFFB7D7A8),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 7,
                  runSpacing: 4,
                  children: [
                    Text(
                      _displayUsername(entry.username),
                      softWrap: true,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isCurrentUser
                            ? const Color(0xFFD6B46A)
                            : Colors.white,
                      ),
                    ),
                    if (isCurrentUser)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD6B46A),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          AppLocalizations.of(context).youBadge,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF192820),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  AppFormatters.formatNumbersInText(
                    AppLocalizations.of(context)
                        .playerSolvedPuzzleCount(entry.solvedCount),
                    [entry.solvedCount],
                    Localizations.localeOf(context),
                  ),
                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
          ),
          Flexible(
            child: Text(
              AppFormatters.integer(
                entry.totalScore.round(),
                Localizations.localeOf(context),
              ),
              style: TextStyle(
                fontSize: isCurrentUser ? 18 : 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFFB7D7A8),
              ),
            ),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.star_rounded, size: 17, color: Color(0xFFD6B46A)),
        ],
      ),
    );
  }
}
