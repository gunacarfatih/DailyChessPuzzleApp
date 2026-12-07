part of '../profile_watch_page.dart';

mixin _WatchFormatters on _ProfileWatchBase {
  // ---------------------------------------------------------
  // MOVE INFORMATION
  // ---------------------------------------------------------

  @override
  bool get _isFinished {
    return _moves.isNotEmpty && _index == _moves.length;
  }

  @override
  double get _progress {
    if (_moves.isEmpty) return 0;

    return (_index / _moves.length).clamp(0.0, 1.0).toDouble();
  }

  @override
  String get _currentMoveLabel {
    if (_index == 0) {
      return _l10n.initialPosition;
    }

    if (_index > _sanMoves.length) {
      return '';
    }

    return _l10n.lastMoveValue(_sanMoves[_index - 1]);
  }

  @override
  String get _currentTurnLabel {
    if (_positions.isEmpty) return '';

    final position = _positions[_index];

    if (position.isCheckmate) {
      return _l10n.checkmate;
    }

    if (_isFinished) {
      return _l10n.solutionCompleted;
    }

    final side = position.turn == Side.white ? 'white' : 'black';

    return position.isCheck
        ? _l10n.chessSideInCheck(side)
        : _l10n.chessTurn(side);
  }

  @override
  String _difficultyName(int rating) {
    if (rating <= 1000) return _l10n.difficultyEasy;
    if (rating <= 2000) return _l10n.difficultyMedium;

    return _l10n.difficultyHard;
  }

  @override
  Color _difficultyColor(int rating) {
    if (rating <= 1000) return _green;
    if (rating <= 2000) return _gold;

    return _red;
  }

  @override
  String _formatDate(DateTime date) {
    return AppFormatters.date(date, Localizations.localeOf(context));
  }

  @override
  String _speedLabel(double speed) {
    if (speed == 1.0) return '1x';
    if (speed == 2.0) return '2x';

    return '${AppFormatters.decimal(speed, Localizations.localeOf(context))}x';
  }
}
