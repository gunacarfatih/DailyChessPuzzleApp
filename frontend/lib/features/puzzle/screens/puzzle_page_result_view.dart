part of 'puzzle_page.dart';

mixin _PuzzleResultView on _PuzzlePageBase {
  @override
  Widget _buildBonusResultBody() {
    if (_bonusSaveFailed) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(AppLocalizations.of(context).bonusResultSaveFailed),
            TextButton(
              onPressed: () =>
                  _finishBonusPuzzle(generation: _puzzleGeneration),
              child: Text(AppLocalizations.of(context).retry),
            ),
          ],
        ),
      );
    }
    final depleted = _isBonusScoreDepleted;
    final expired = _isBonusExpired && !depleted;
    final resultColor = expired || depleted
        ? const Color(0xFFE69A91)
        : _secondary;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Icon(
            depleted
                ? Icons.cancel_outlined
                : expired
                ? Icons.timer_off
                : Icons.emoji_events,
            size: 76,
            color: resultColor,
          ),
          const SizedBox(height: 20),
          Text(
            depleted
                ? AppLocalizations.of(context).scoreDepleted
                : expired
                ? AppLocalizations.of(context).bonusExpiredTitle
                : AppLocalizations.of(context).bonusCompletedTitle,
            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            depleted
                ? AppLocalizations.of(context).scoreDepletedDescription
                : expired
                ? AppLocalizations.of(context).bonusExpiredDescription
                : AppLocalizations.of(context).bonusSuccessDescription,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 28),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: resultColor.withValues(alpha: 0.25)),
            ),
            child: Column(
              children: [
                Text(
                  AppLocalizations.of(context).yourBonusScore,
                  style: const TextStyle(color: Colors.white70, fontSize: 15),
                ),
                const SizedBox(height: 12),
                Text(
                  AppFormatters.integer(
                    depleted ? 0 : (_bonusScore ?? 0).round(),
                    Localizations.localeOf(context),
                  ),
                  style: TextStyle(
                    color: resultColor,
                    fontSize: 42,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  expired
                      ? AppLocalizations.of(context).bonusNoScore
                      : AppLocalizations.of(context).bonusScoreRecorded,
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: double.infinity,
              minHeight: 52,
            ),
            child: ElevatedButton.icon(
              onPressed: _isBonusSubmitting || _showBonusCompletionAnimation
                  ? null
                  : _returnToDailyPuzzle,
              icon: const Icon(Icons.arrow_back),
              label: Text(AppLocalizations.of(context).returnToDailyPuzzle),
            ),
          ),
          if (!depleted &&
              _bonusFeedback(AppLocalizations.of(context)).isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              _bonusFeedback(AppLocalizations.of(context)),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget _buildResultBody() {
    final depleted = _isScoreDepleted;
    final resultColor = depleted ? const Color(0xFFE69A91) : _secondary;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          Center(
            child: Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                color: resultColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                depleted
                    ? Icons.cancel_outlined
                    : _isReplay
                    ? Icons.replay_rounded
                    : Icons.emoji_events,
                size: 64,
                color: resultColor,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            depleted
                ? AppLocalizations.of(context).scoreDepleted
                : _isReplay
                ? AppLocalizations.of(context).replayCongratulations
                : AppLocalizations.of(context).greatJob,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Text(
            depleted
                ? AppLocalizations.of(context).scoreDepletedDescription
                : _isReplay
                ? AppLocalizations.of(context).replayResultDescription
                : AppLocalizations.of(context).dailyPuzzleSuccessDescription,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: Colors.white70),
          ),
          const SizedBox(height: 26),
          _buildResultScoreCard(),
          const SizedBox(height: 18),
          _buildResultStatistics(),
          if (_isAuthenticated && _isBonusEligible) ...[
            const SizedBox(height: 22),
            _buildBonusEntryCard(),
          ],
          if (_isAuthenticated && _isBonusLoading && !_isBonusEligible) ...[
            const SizedBox(height: 18),
            const Center(child: CircularProgressIndicator(color: _primary)),
          ],
          if (_submissionError != null) ...[
            const SizedBox(height: 16),
            _buildSubmissionError(),
          ],
          const SizedBox(height: 24),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _loadTodayPuzzle,
              icon: const Icon(Icons.arrow_back),
              label: Text(
                AppLocalizations.of(context).returnToDailyPuzzle,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBonusEntryCard() {
    final depleted = _isBonusScoreDepleted;
    final alreadyClosed = _isBonusCompleted || _isBonusExpired || depleted;
    final alreadyStarted = _isBonusStarted && !alreadyClosed;

    String description;

    if (_isBonusExpired) {
      description = AppLocalizations.of(context).todayBonusExpired;
    } else if (_isBonusCompleted) {
      description = AppLocalizations.of(context).todayBonusCompleted;
    } else if (alreadyStarted) {
      description = AppLocalizations.of(context).bonusActiveDescription;
    } else {
      description = AppLocalizations.of(context).bonusEarnedDescription;
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _secondary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _secondary.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Icon(
            depleted
                ? Icons.cancel_outlined
                : alreadyClosed
                ? Icons.emoji_events
                : alreadyStarted
                ? Icons.timer
                : Icons.bolt,
            color: _secondary,
            size: 36,
          ),
          const SizedBox(height: 10),
          Text(
            alreadyClosed
                ? AppLocalizations.of(context).bonusPuzzleResult
                : alreadyStarted
                ? AppLocalizations.of(context).bonusAttemptStarted
                : AppLocalizations.of(context).bonusPuzzleEarned,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _secondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          if (alreadyStarted) ...[
            const SizedBox(height: 14),
            Text(
              AppFormatters.formatNumbersInText(
                AppLocalizations.of(context)
                    .serverRemainingTime(_bonusRemainingSeconds),
                [_bonusRemainingSeconds],
                Localizations.localeOf(context),
              ),
              style: const TextStyle(
                color: _secondary,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
          if (!alreadyClosed && !alreadyStarted) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isBonusLoading ? null : _startBonusPuzzle,
                icon: const Icon(Icons.play_arrow),
                label: Text(
                  _isBonusLoading
                      ? AppLocalizations.of(context).loading
                      : AppLocalizations.of(context).openBonusPuzzle,
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _secondary,
                  foregroundColor: _background,
                ),
              ),
            ),
          ],
          if (alreadyClosed && _bonusScore != null) ...[
            const SizedBox(height: 12),
            Text(
              AppFormatters.formatNumbersInText(
                AppLocalizations.of(context)
                    .bonusScoreValue(_bonusScore?.round() ?? 0),
                [_bonusScore?.round() ?? 0],
                Localizations.localeOf(context),
              ),
              style: const TextStyle(
                color: _primary,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
          if (_bonusError != null) ...[
            const SizedBox(height: 10),
            Text(
              _failureMessage(_bonusError!),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFE69A91), fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResultScoreCard() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _secondary.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          const Icon(Icons.stars, size: 36, color: _secondary),
          const SizedBox(height: 12),
          Text(
            AppLocalizations.of(context).sessionScore,
            style: const TextStyle(fontSize: 15, color: Colors.white70),
          ),
          const SizedBox(height: 8),
          Text(
            AppFormatters.integer(
              (_sessionScore ?? 0).round(),
              Localizations.localeOf(context),
            ),
            style: const TextStyle(
              fontSize: 42,
              fontWeight: FontWeight.bold,
              color: _secondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppLocalizations.of(context).sessionScoreDescription,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: Colors.white60),
          ),
          if (_isAuthenticated) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Divider(color: Colors.white12),
            ),
            Text(
              AppLocalizations.of(context).acceptedDailyScore,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.white70),
            ),
            const SizedBox(height: 8),
            if (_acceptedScore != null)
              Text(
                '${_acceptedScore?.round() ?? 0}',
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  color: _primary,
                ),
              )
            else
              Text(
                AppLocalizations.of(context).scoreUnavailable,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: Colors.white60),
              ),
            const SizedBox(height: 8),
            Text(
              _isReplay
                  ? AppLocalizations.of(context).replayScorePreserved
                  : AppLocalizations.of(context).firstDailyScoreDescription,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.white54),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResultStatistics() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              AppLocalizations.of(context).attemptStatistics,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 18),
          _buildStatisticRow(
            icon: Icons.timer_outlined,
            label: AppLocalizations.of(context).solutionTime,
            value: _formatTime(_elapsedSeconds),
          ),
          const Divider(height: 24, color: Colors.white12),
          _buildStatisticRow(
            icon: Icons.close,
            label: AppLocalizations.of(context).wrongMove,
            value: '$_wrongMoves',
          ),
          const Divider(height: 24, color: Colors.white12),
          _buildStatisticRow(
            icon: Icons.lightbulb_outline,
            label: AppLocalizations.of(context).hintUsage,
            value: AppFormatters.integer(
              _hintCount,
              Localizations.localeOf(context),
            ),
          ),
          const Divider(height: 24, color: Colors.white12),
          _buildStatisticRow(
            icon: Icons.check_circle_outline,
            label: AppLocalizations.of(context).puzzleStatus,
            value: _isScoreDepleted
                ? AppLocalizations.of(context).scoreDepleted
                : AppLocalizations.of(context).completed,
            valueColor: _isScoreDepleted ? const Color(0xFFE69A91) : _primary,
          ),
        ],
      ),
    );
  }

  Widget _buildSubmissionError() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.redAccent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppLocalizations.of(context).operationFailed,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.redAccent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _failureMessage(_submissionError!),
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isSubmitting ? null : _loadTodayPuzzle,
              icon: const Icon(Icons.refresh),
              label: Text(AppLocalizations.of(context).retry),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70, size: 21),
        const SizedBox(width: 10),
        Expanded(child: Text(label)),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 56, color: Color(0xFFE69A91)),
            const SizedBox(height: 16),
            Text(
              AppLocalizations.of(context).puzzleLoadFailed,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            SelectableText(
              _failureMessage(_errorMessage!),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loadTodayPuzzle,
              child: Text(AppLocalizations.of(context).retry),
            ),
          ],
        ),
      ),
    );
  }
}
