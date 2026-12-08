part of '../profile_watch_page.dart';

mixin _WatchThemes on _ProfileWatchBase {
  // ---------------------------------------------------------
  // PUZZLE THEMES
  // ---------------------------------------------------------

  @override
  Widget _buildThemes(ProfileWatchData data) {
    final themes = data.themeList.toSet().toList();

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
              const Icon(Icons.sell_outlined, color: _gold, size: 18),
              const SizedBox(width: AppTheme.spacingSm),
              Expanded(
                child: Text(
                  _l10n.puzzleThemes,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppTheme.spacingMd),

          Wrap(
            spacing: 8,
            runSpacing: 8,

            children: [
              for (final theme in themes)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),

                  decoration: BoxDecoration(
                    color: _tile,

                    borderRadius: BorderRadius.circular(AppTheme.smallRadius),

                    border: Border.all(color: _border),
                  ),

                  child: Text(
                    ChessThemeLocalizer.nameOf(_l10n, theme),

                    style: const TextStyle(
                      color: AppTheme.textSecondaryColor,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // INFORMATION NOTE
  // ---------------------------------------------------------

  @override
  Widget _buildInformationNote() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMd),

      decoration: BoxDecoration(
        color: _gold.withValues(alpha: 0.05),

        borderRadius: BorderRadius.circular(AppTheme.mediumRadius),

        border: Border.all(color: _gold.withValues(alpha: 0.15)),
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: _gold, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _l10n.watchInformationNote,
              style: const TextStyle(
                color: AppTheme.textMutedColor,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
