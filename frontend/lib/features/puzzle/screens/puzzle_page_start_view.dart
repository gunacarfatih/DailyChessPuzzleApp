part of 'puzzle_page.dart';

mixin _PuzzleStartView on _PuzzlePageBase {
  @override
  Widget _buildBonusStartOverlay() {
    return Container(
      color: _background.withValues(alpha: 0.65),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(12),
      child: SingleChildScrollView(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _secondary.withValues(alpha: 0.35)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: _secondary.withValues(alpha: 0.13),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.bolt, color: _secondary, size: 36),
              ),
              const SizedBox(height: 18),
              Text(
                AppLocalizations.of(context).bonusWaiting,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                AppLocalizations.of(context).bonusStartDescription,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: double.infinity,
                  minHeight: 48,
                ),
                child: ElevatedButton.icon(
                  onPressed: _isBonusLoading ? null : _beginBonusPuzzle,
                  icon: _isBonusLoading
                      ? const SizedBox(
                          width: 19,
                          height: 19,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _background,
                          ),
                        )
                      : const Icon(Icons.play_arrow_rounded, size: 27),
                  label: Text(
                    _isBonusLoading
                        ? AppLocalizations.of(context).starting
                        : AppLocalizations.of(context).startBonusPuzzle,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _secondary,
                    foregroundColor: _background,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: double.infinity,
                  minHeight: 48,
                ),
                child: TextButton.icon(
                  onPressed: _isBonusLoading ? null : _returnToDailyPuzzle,
                  icon: const Icon(Icons.arrow_back),
                  label: Text(AppLocalizations.of(context).returnToDailyPuzzle),
                  style: TextButton.styleFrom(foregroundColor: Colors.white70),
                ),
              ),
              if (_bonusError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _failureMessage(_bonusError!),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFE69A91),
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget _buildStartOverlay() {
    final canShowBonus = _isAuthenticated && _isBonusEligible;
    final bonusClosed = _isBonusCompleted || _isBonusExpired;

    String bonusButtonText;

    if (_isBonusCompleted) {
      bonusButtonText = AppLocalizations.of(context).bonusPuzzleCompleted;
    } else if (_isBonusExpired) {
      bonusButtonText = AppLocalizations.of(context).bonusExpiredTitle;
    } else if (_isBonusStarted) {
      bonusButtonText = AppLocalizations.of(context).continueBonusPuzzle;
    } else {
      bonusButtonText = AppLocalizations.of(context).solveBonusPuzzle;
    }

    return Container(
      color: _background.withValues(alpha: 0.55),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(12),
      child: SingleChildScrollView(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _primary.withValues(alpha: 0.25)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: _primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_open_rounded,
                  color: _primary,
                  size: 34,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                AppLocalizations.of(context).puzzleWaiting,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _hasSubmitted
                    ? AppLocalizations.of(context)
                          .dailyPuzzleAlreadySolvedDescription
                    : AppLocalizations.of(context).puzzleStartDescription,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: double.infinity,
                  minHeight: 48,
                ),
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _startPuzzle,
                  icon: const Icon(Icons.replay_rounded, size: 24),
                  label: Text(
                    _hasSubmitted
                        ? AppLocalizations.of(context).solveAgain
                        : AppLocalizations.of(context).startPuzzle,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    foregroundColor: _background,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              if (canShowBonus) ...[
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: double.infinity,
                    minHeight: 54,
                  ),
                  child: OutlinedButton.icon(
                    onPressed: _isBonusLoading || bonusClosed
                        ? null
                        : _startBonusPuzzle,
                    icon: Icon(
                      _isBonusCompleted
                          ? Icons.emoji_events
                          : _isBonusExpired
                          ? Icons.timer_off
                          : Icons.bolt,
                    ),
                    label: Text(
                      _isBonusLoading
                          ? AppLocalizations.of(context).loading
                          : bonusButtonText,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _secondary,
                      side: BorderSide(
                        color: _secondary.withValues(alpha: 0.7),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
              if (_isSubmitting || _isBonusLoading) ...[
                const SizedBox(height: 14),
                const CircularProgressIndicator(color: _primary),
              ],
              if (_submissionError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _failureMessage(_submissionError!),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFE69A91),
                    fontSize: 12,
                  ),
                ),
              ],
              if (_bonusError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _failureMessage(_bonusError!),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFE69A91),
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
  // ------------------------------------------------------------
  // GÜNLÜK BULMACA BİLGİ KARTLARI
  // ------------------------------------------------------------

  @override
  Widget _buildPuzzleInfo() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.extension_rounded,
              color: _primary,
              size: 25,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context).dailyPuzzle,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  AppFormatters.formatNumbersInText(
                    AppLocalizations.of(context).puzzleNumber(_puzzle!.id),
                    [_puzzle!.id],
                    Localizations.localeOf(context),
                  ),
                  style: const TextStyle(fontSize: 12, color: Colors.white54),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _secondary.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              switch (_puzzle!.difficulty.trim().toLowerCase()) {
                'kolay' ||
                'easy' => AppLocalizations.of(context).difficultyEasy,
                'orta' ||
                'medium' => AppLocalizations.of(context).difficultyMedium,
                'zor' || 'hard' => AppLocalizations.of(context).difficultyHard,
                _ => _puzzle!.difficulty,
              },
              style: const TextStyle(
                color: _secondary,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget _buildMiniStatistic({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 17),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // SONUÇ EKRANI
  // ------------------------------------------------------------
}
