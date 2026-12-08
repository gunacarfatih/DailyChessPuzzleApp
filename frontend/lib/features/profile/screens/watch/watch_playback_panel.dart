part of '../profile_watch_page.dart';

mixin _WatchPlaybackPanel on _ProfileWatchBase {
  // ---------------------------------------------------------
  // PLAYBACK PANEL
  // ---------------------------------------------------------

  @override
  Widget _buildPlaybackPanel() {
    final progressPercentage = (_progress * 100).round();

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingLg),

      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(AppTheme.largeRadius),
        border: Border.all(color: _border),
      ),

      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _currentMoveLabel,

                  style: const TextStyle(
                    color: _gold,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              Flexible(
                child: Text(
                  '$_index / ${_moves.length}',

                  style: const TextStyle(
                    color: AppTheme.textSecondaryColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppTheme.spacingSm),

          Row(
            children: [
              Icon(
                _isFinished ? Icons.check_circle_outline : Icons.info_outline,

                size: 16,

                color: _isFinished ? _green : AppTheme.textMutedColor,
              ),

              const SizedBox(width: 6),

              Expanded(
                child: Text(
                  _currentTurnLabel,

                  style: TextStyle(
                    fontSize: 12,

                    color: _isFinished ? _green : AppTheme.textMutedColor,
                  ),
                ),
              ),

              Text(
                AppFormatters.percentValue(
                  progressPercentage,
                  Localizations.localeOf(context),
                ),

                style: const TextStyle(
                  color: _gold,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          const SizedBox(height: AppTheme.spacingSm),

          _buildProgressSlider(),

          const SizedBox(height: AppTheme.spacingSm),

          _buildPlaybackControls(),

          const SizedBox(height: AppTheme.spacingLg),

          const Divider(height: 1, color: _border),

          const SizedBox(height: AppTheme.spacingLg),

          _buildPlaybackSpeedSelector(),
        ],
      ),
    );
  }

  Widget _buildProgressSlider() {
    if (_moves.isEmpty) {
      return const SizedBox.shrink();
    }

    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        activeTrackColor: _gold,
        inactiveTrackColor: _border,
        thumbColor: _gold,

        overlayColor: _gold.withValues(alpha: 0.12),

        trackHeight: 4,

        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
      ),

      child: Slider(
        min: 0,
        max: _moves.length.toDouble(),

        divisions: _moves.length,

        value: _index.toDouble(),

        label: '$_index / ${_moves.length}',
        semanticFormatterCallback: (value) => AppFormatters.formatNumbersInText(
          _l10n.moveProgress(value.round(), _moves.length),
          [value.round(), _moves.length],
          Localizations.localeOf(context),
        ),

        onChangeStart: _canNavigate ? (_) => _pausePlayback() : null,

        onChanged: _canNavigate ? _seekToMove : null,
      ),
    );
  }

  // ---------------------------------------------------------
  // PLAYBACK BUTTONS
  // ---------------------------------------------------------

  Widget _buildPlaybackControls() {
    final canNavigate = _canNavigate;

    final canGoBack = canNavigate && _index > 0;

    final canGoForward = canNavigate && _index < _moves.length;

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppTheme.spacingSm,
      runSpacing: AppTheme.spacingSm,

      children: [
        _buildControlButton(
          icon: Icons.first_page,
          tooltip: _l10n.initialPosition,
          onPressed: canGoBack ? _goToFirstMove : null,
        ),

        _buildControlButton(
          icon: Icons.chevron_left,
          tooltip: _l10n.previousMove,
          onPressed: canGoBack ? _goToPreviousMove : null,
        ),

        _buildPlayButton(),

        _buildControlButton(
          icon: Icons.chevron_right,
          tooltip: _l10n.nextMove,
          onPressed: canGoForward ? _goToNextMove : null,
        ),

        _buildControlButton(
          icon: Icons.last_page,
          tooltip: _l10n.finalPosition,
          onPressed: canGoForward ? _goToLastMove : null,
        ),
      ],
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) {
    return IconButton(
      onPressed: onPressed,

      tooltip: tooltip,

      style: IconButton.styleFrom(
        backgroundColor: _tile,
        foregroundColor: _gold,
        disabledForegroundColor: Colors.white24,

        minimumSize: const Size.square(AppTheme.minimumTouchSize),
        tapTargetSize: MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,

        padding: EdgeInsets.zero,
      ),

      icon: Icon(icon, size: 25),
    );
  }

  Widget _buildPlayButton() {
    final icon = _isPlaying
        ? Icons.pause_rounded
        : _isFinished
        ? Icons.replay_rounded
        : Icons.play_arrow_rounded;

    final tooltip = _isPlaying
        ? _l10n.pausePlayback
        : _isFinished
        ? _l10n.replayPlayback
        : _l10n.playPlayback;

    return IconButton(
      onPressed: _canNavigate && _appIsActive ? _togglePlayback : null,

      tooltip: tooltip,

      style: IconButton.styleFrom(
        backgroundColor: _gold,
        foregroundColor: _background,

        disabledBackgroundColor: _tile,
        disabledForegroundColor: Colors.white24,

        minimumSize: const Size(56, 56),

        padding: EdgeInsets.zero,
      ),

      icon: Icon(icon, size: 32),
    );
  }

  // ---------------------------------------------------------
  // PLAYBACK SPEED
  // ---------------------------------------------------------

  Widget _buildPlaybackSpeedSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Row(
          children: [
            const Icon(Icons.speed, color: AppTheme.textMutedColor, size: 18),

            const SizedBox(width: AppTheme.spacingSm),

            Expanded(
              child: Text(
                _l10n.playbackSpeed,

                style: const TextStyle(
                  color: AppTheme.textSecondaryColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxWidth < 240 ||
                MediaQuery.textScalerOf(context).scale(13) > 19.5;
            final columns = compact ? 2 : 4;
            final width = math.max(
              0.0,
              (constraints.maxWidth - AppTheme.spacingSm * (columns - 1)) /
                  columns,
            );

            return Wrap(
              spacing: AppTheme.spacingSm,
              runSpacing: AppTheme.spacingSm,
              children: [
                for (final speed in _playbackSpeeds)
                  SizedBox(width: width, child: _buildSpeedButton(speed)),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildSpeedButton(double speed) {
    final selected = _playbackSpeed == speed;

    return Material(
      color: selected ? _gold : _tile,

      borderRadius: BorderRadius.circular(AppTheme.smallRadius),

      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.smallRadius),

        onTap: _canNavigate ? () => _setPlaybackSpeed(speed) : null,

        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppTheme.minimumTouchSize,
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 11),

          child: Text(
            _speedLabel(speed),

            textAlign: TextAlign.center,

            style: TextStyle(
              color: selected ? _background : AppTheme.textSecondaryColor,

              fontSize: 13,

              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
