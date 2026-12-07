part of '../profile_watch_page.dart';

mixin _WatchSession on _ProfileWatchBase {
  // ---------------------------------------------------------
  // SESSION SECURITY
  // ---------------------------------------------------------

  @override
  bool get _hasCurrentSession {
    final auth = _authProvider;

    return mounted &&
        !_sessionInvalidated &&
        auth != null &&
        auth.isLoggedIn &&
        _userId != null &&
        _sessionGeneration != null &&
        auth.userId == _userId &&
        auth.sessionGeneration == _sessionGeneration;
  }

  @override
  bool _isCurrentRequest(int generation) {
    return _hasCurrentSession && generation == _requestGeneration;
  }

  @override
  bool get _canNavigate {
    return _hasCurrentSession &&
        !_loading &&
        _error == null &&
        _game != null &&
        _board != null &&
        _positions.isNotEmpty &&
        _moves.isNotEmpty;
  }

  @override
  void _handleAuthChanged() {
    if (!mounted || _sessionInvalidated || _sessionGeneration == null) {
      return;
    }

    if (_hasCurrentSession) return;

    _requestGeneration++;

    _cancelToken?.cancel('Watch session changed');

    _cancelToken = null;

    _cancelPlaybackTimer();

    setState(() {
      _sessionInvalidated = true;
      _isPlaying = false;
      _loading = false;
      _error = null;

      _game = null;
      _moves = const [];
      _sanMoves = const [];
      _positions = const [];

      _index = 0;
    });
  }
}
