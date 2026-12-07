part of '../profile_watch_page.dart';

mixin _WatchContent on _ProfileWatchBase {
  // ---------------------------------------------------------
  // SOLUTION CONTENT
  // ---------------------------------------------------------

  Widget _buildSolution(ProfileWatchData data) {
    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final availableWidth = math.max(0.0, constraints.maxWidth - 24);

          final boardSize = math.min(availableWidth, 520.0);

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),

            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),

            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,

                  children: [
                    _buildPuzzleHeader(data),

                    const SizedBox(height: AppTheme.spacingLg),

                    _buildBoard(boardSize),

                    const SizedBox(height: AppTheme.spacingLg),

                    _buildPlaybackPanel(),

                    const SizedBox(height: AppTheme.spacingLg),

                    _buildMoveList(),

                    if (data.themeList.isNotEmpty) ...[
                      const SizedBox(height: AppTheme.spacingLg),

                      _buildThemes(data),
                    ],

                    const SizedBox(height: AppTheme.spacingLg),

                    _buildInformationNote(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
