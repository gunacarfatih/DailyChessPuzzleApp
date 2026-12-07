part of '../profile_watch_page.dart';

mixin _WatchPlayback on _ProfileWatchBase {
  // ---------------------------------------------------------
  // MOVE NAVIGATION
  // ---------------------------------------------------------

  @override
  void _goToMove(int target, {bool fromPlayback = false, bool animate = true}) {
    if (!fromPlayback) {
      _pausePlayback();
    }

    if (!_canNavigate) return;

    final next = target.clamp(0, _moves.length).toInt();

    if (next == _index) return;

    final shouldAnimate =
        animate &&
        !MediaQuery.disableAnimationsOf(context) &&
        next == _index + 1;

    try {
      setState(() {
        _index = next;

        _syncBoard(animate: shouldAnimate);
      });
    } catch (_) {
      _cancelPlaybackTimer();

      setState(() {
        _isPlaying = false;
        _error = (l10n) => l10n.watchPositionFailed;
      });
    }
  }

  @override
  void _goToFirstMove() {
    _goToMove(0, animate: false);
  }

  @override
  void _goToPreviousMove() {
    _goToMove(_index - 1, animate: false);
  }

  @override
  void _goToNextMove() {
    _goToMove(_index + 1);
  }

  @override
  void _goToLastMove() {
    _goToMove(_moves.length, animate: false);
  }

  @override
  void _seekToMove(double value) {
    _goToMove(value.round(), animate: false);
  }

  // ---------------------------------------------------------
  // AUTOMATIC PLAYBACK
  // ---------------------------------------------------------

  Duration get _playbackInterval {
    final milliseconds = (_basePlaybackMilliseconds / _playbackSpeed).round();

    return Duration(milliseconds: milliseconds);
  }

  @override
  void _cancelPlaybackTimer() {
    _playbackTimer?.cancel();
    _playbackTimer = null;
  }

  @override
  void _pausePlayback() {
    _cancelPlaybackTimer();

    if (!mounted || !_isPlaying) return;

    setState(() {
      _isPlaying = false;
    });
  }

  @override
  void _togglePlayback() {
    if (_isPlaying) {
      _pausePlayback();
    } else {
      _startPlayback();
    }
  }

  void _startPlayback() {
    if (!_canNavigate || !_appIsActive || _isPlaying) {
      return;
    }

    if (_index >= _moves.length) {
      _goToMove(0, animate: false);
    }

    if (!_canNavigate) return;

    setState(() {
      _isPlaying = true;
    });

    _scheduleNextMove();
  }

  void _scheduleNextMove() {
    _cancelPlaybackTimer();

    if (!_isPlaying || !_canNavigate || !_appIsActive) {
      _pausePlayback();
      return;
    }

    if (_index >= _moves.length) {
      _pausePlayback();
      return;
    }

    final generation = _requestGeneration;

    _playbackTimer = Timer(_playbackInterval, () {
      _playbackTimer = null;

      if (!mounted) return;

      if (!_isPlaying ||
          !_appIsActive ||
          !_isCurrentRequest(generation) ||
          !_canNavigate ||
          ModalRoute.of(context)?.isCurrent != true) {
        _pausePlayback();
        return;
      }

      _goToMove(_index + 1, fromPlayback: true);

      if (!_canNavigate || _index >= _moves.length) {
        _pausePlayback();
        return;
      }

      _scheduleNextMove();
    });
  }

  @override
  void _setPlaybackSpeed(double speed) {
    if (!_canNavigate ||
        !_playbackSpeeds.contains(speed) ||
        speed == _playbackSpeed) {
      return;
    }

    setState(() {
      _playbackSpeed = speed;
    });

    if (_isPlaying) {
      _scheduleNextMove();
    }
  }
}
