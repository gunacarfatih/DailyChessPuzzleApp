part of '../profile_watch_page.dart';

mixin _WatchHeader on _ProfileWatchBase {
  // ---------------------------------------------------------
  // PUZZLE HEADER
  // ---------------------------------------------------------

  @override
  Widget _buildPuzzleHeader(ProfileWatchData data) {
    final difficultyColor = _difficultyColor(data.rating);

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingLg),

      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(AppTheme.largeRadius),
        border: Border.all(color: _border),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,

                decoration: BoxDecoration(
                  color: _gold.withValues(alpha: 0.12),

                  borderRadius: BorderRadius.circular(AppTheme.mediumRadius),
                ),

                child: const Icon(
                  Icons.psychology_alt_outlined,
                  color: _gold,
                  size: 26,
                ),
              ),

              const SizedBox(width: AppTheme.spacingMd),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      _l10n.puzzleSolution,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      AppFormatters.formatNumbersInText(
                        _l10n.puzzleNumber(data.puzzleId),
                        [data.puzzleId],
                        Localizations.localeOf(context),
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMutedColor,
                      ),
                    ),
                  ],
                ),
              ),

              Text(
                _formatDate(data.submittedAtUtc),
                style: const TextStyle(
                  color: AppTheme.textMutedColor,
                  fontSize: 12,
                ),
              ),
            ],
          ),

          const SizedBox(height: AppTheme.spacingLg),

          Wrap(
            spacing: 8,
            runSpacing: 8,

            children: [
              _buildInfoChip(
                icon: Icons.bar_chart,
                label: _l10n.puzzleRatingValue(data.rating),
                color: _gold,
              ),

              _buildInfoChip(
                icon: Icons.speed,
                label: _difficultyName(data.rating),
                color: difficultyColor,
              ),

              _buildInfoChip(
                icon: Icons.flag_outlined,
                label: _solverSide == Side.white
                    ? _l10n.solvedWithWhite
                    : _l10n.solvedWithBlack,
                color: AppTheme.textSecondaryColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),

      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),

        borderRadius: BorderRadius.circular(AppTheme.smallRadius),

        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),

      child: Row(
        mainAxisSize: MainAxisSize.min,

        children: [
          Icon(icon, color: color, size: 15),

          const SizedBox(width: 6),

          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
