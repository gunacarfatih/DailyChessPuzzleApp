part of '../profile_watch_page.dart';

mixin _WatchLoader on _ProfileWatchBase {
  // ---------------------------------------------------------
  // LOAD SOLUTION
  // ---------------------------------------------------------

  @override
  Future<void> _load() async {
    if (!mounted || _sessionInvalidated) return;

    final auth = _authProvider;

    if (auth == null || !auth.isLoggedIn || auth.userId == null) {
      _cancelPlaybackTimer();

      setState(() {
        _isPlaying = false;
        _loading = false;
        _error = (l10n) => l10n.watchLoginRequired;
      });

      return;
    }

    if (_sessionGeneration != null && !_hasCurrentSession) {
      _handleAuthChanged();
      return;
    }

    final generation = ++_requestGeneration;

    _cancelPlaybackTimer();

    _cancelToken?.cancel('Previous watch request cancelled');

    final token = CancelToken();

    _cancelToken = token;

    _sessionGeneration = auth.sessionGeneration;
    _userId = auth.userId;

    setState(() {
      _isPlaying = false;
      _loading = true;
      _error = null;
      _notFound = false;

      _game = null;
      _moves = const [];
      _sanMoves = const [];
      _positions = const [];

      _index = 0;
    });

    try {
      final data = await context.read<ProfileProvider>().watch(
        widget.attemptId,
        cancelToken: token,
      );

      if (!_isCurrentRequest(generation)) return;

      final moves = List<String>.unmodifiable(
        data.moveList.map((move) => move.trim()),
      );

      final prepared = _buildPositions(data.fen, moves);

      if (!_isCurrentRequest(generation)) return;

      setState(() {
        _game = data;
        _moves = moves;
        _sanMoves = prepared.sanMoves;
        _positions = prepared.positions;

        _index = 0;

        // Lichess puzzle format:
        // The first move belongs to the opponent.
        _solverSide = _positions[1].turn;

        _orientation = _solverSide;

        _syncBoard(animate: false);

        _loading = false;
        _error = null;
      });
    } on ProfileRequestException catch (error) {
      if (!_isCurrentRequest(generation)) return;

      _setLoadError(
        (l10n) => ApiErrorLocalizer.message(l10n, error.failure),
        notFound:
            error.failure.status == 404 ||
            error.failure.errorCode == 'PROFILE_ATTEMPT_NOT_FOUND',
      );
    } on DioException catch (error) {
      if (!_isCurrentRequest(generation)) return;

      _setLoadError(
        error.type == DioExceptionType.cancel
            ? ((AppLocalizations l10n) => l10n.watchLoadCancelled)
            : ((AppLocalizations l10n) => l10n.watchLoadFailed),
      );
    } on FormatException {
      if (!_isCurrentRequest(generation)) return;

      _setLoadError((l10n) => l10n.watchInvalidPuzzle);
    } catch (_) {
      if (!_isCurrentRequest(generation)) return;

      _setLoadError((AppLocalizations l10n) => l10n.watchLoadFailed);
    } finally {
      if (identical(_cancelToken, token)) {
        _cancelToken = null;
      }
    }
  }

  void _setLoadError(
    String Function(AppLocalizations) message, {
    bool notFound = false,
  }) {
    if (!mounted) return;

    _cancelPlaybackTimer();

    setState(() {
      _isPlaying = false;
      _loading = false;
      _error = message;
      _notFound = notFound;
    });
  }
}
