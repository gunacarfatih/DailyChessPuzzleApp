import 'dart:async';
import 'dart:math' as math;

import 'package:chessground/chessground.dart';
import 'package:dartchess/dartchess.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/profile_provider.dart';
import '../models/profile_watch_data.dart';
import '../widgets/profile_state_widgets.dart';

class ProfileWatchPage extends StatefulWidget {
  const ProfileWatchPage({super.key, required this.attemptId});

  final int attemptId;

  @override
  State<ProfileWatchPage> createState() => _ProfileWatchPageState();
}

class _ProfileWatchPageState extends State<ProfileWatchPage>
    with WidgetsBindingObserver {
  static const Color _gold = AppTheme.profileGoldColor;
  static const Color _background = AppTheme.profileBackgroundColor;
  static const Color _surface = AppTheme.profileSurfaceColor;
  static const Color _tile = AppTheme.profileTileColor;
  static const Color _border = AppTheme.profileBorderColor;
  static const Color _green = AppTheme.successColor;
  static const Color _red = AppTheme.errorColor;

  static const int _basePlaybackMilliseconds = 1000;

  static const List<double> _playbackSpeeds = [0.5, 1.0, 1.5, 2.0];

  ProfileWatchData? _game;

  String? _error;
  bool _notFound = false;

  bool _loading = true;
  bool _sessionInvalidated = false;

  List<String> _moves = const [];
  List<String> _sanMoves = const [];
  List<Position> _positions = const [];

  int _index = 0;
  int _requestGeneration = 0;

  int? _sessionGeneration;
  int? _userId;

  AuthProvider? _authProvider;
  CancelToken? _cancelToken;

  ChessboardController? _board;

  Side _orientation = Side.white;
  Side _solverSide = Side.white;

  Timer? _playbackTimer;

  bool _isPlaying = false;

  double _playbackSpeed = 1.0;

  bool _appIsActive = true;

  // ---------------------------------------------------------
  // INITIALIZATION
  // ---------------------------------------------------------

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    final lifecycleState = WidgetsBinding.instance.lifecycleState;

    _appIsActive =
        lifecycleState == null || lifecycleState == AppLifecycleState.resumed;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      _authProvider = context.read<AuthProvider>();

      _authProvider?.addListener(_handleAuthChanged);

      unawaited(_load());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (!mounted || active == _appIsActive) return;
    if (!active) {
      _cancelPlaybackTimer();
    }
    setState(() {
      _appIsActive = active;
      if (!active) _isPlaying = false;
    });
  }

  // ---------------------------------------------------------
  // SESSION SECURITY
  // ---------------------------------------------------------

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

  bool _isCurrentRequest(int generation) {
    return _hasCurrentSession && generation == _requestGeneration;
  }

  bool get _canNavigate {
    return _hasCurrentSession &&
        !_loading &&
        _error == null &&
        _game != null &&
        _board != null &&
        _positions.isNotEmpty &&
        _moves.isNotEmpty;
  }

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

  // ---------------------------------------------------------
  // LOAD SOLUTION
  // ---------------------------------------------------------

  Future<void> _load() async {
    if (!mounted || _sessionInvalidated) return;

    final auth = _authProvider;

    if (auth == null || !auth.isLoggedIn || auth.userId == null) {
      _cancelPlaybackTimer();

      setState(() {
        _isPlaying = false;
        _loading = false;
        _error = 'Çözümü izlemek için giriş yapmalısınız.';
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
        error.message,
        notFound:
            error.status == 404 ||
            error.errorCode == 'PROFILE_ATTEMPT_NOT_FOUND',
      );
    } on DioException catch (error) {
      if (!_isCurrentRequest(generation)) return;

      _setLoadError(
        error.type == DioExceptionType.cancel
            ? 'Çözüm yükleme işlemi iptal edildi.'
            : 'Çözüm yüklenemedi.',
      );
    } on FormatException {
      if (!_isCurrentRequest(generation)) return;

      _setLoadError('Bulmaca konumu veya hamle dizisi geçersiz.');
    } catch (_) {
      if (!_isCurrentRequest(generation)) return;

      _setLoadError('Çözüm yüklenemedi.');
    } finally {
      if (identical(_cancelToken, token)) {
        _cancelToken = null;
      }
    }
  }

  void _setLoadError(String message, {bool notFound = false}) {
    if (!mounted) return;

    _cancelPlaybackTimer();

    setState(() {
      _isPlaying = false;
      _loading = false;
      _error = message;
      _notFound = notFound;
    });
  }

  // ---------------------------------------------------------
  // PREPARE CHESS POSITIONS AND SAN MOVES
  // ---------------------------------------------------------

  ({List<Position> positions, List<String> sanMoves}) _buildPositions(
    String fen,
    List<String> moves,
  ) {
    if (fen.trim().isEmpty) {
      throw const FormatException('Puzzle FEN is empty.');
    }

    if (moves.isEmpty) {
      throw const FormatException('Puzzle move sequence is empty.');
    }

    Position position;

    try {
      position = Chess.fromSetup(Setup.parseFen(fen.trim()));
    } catch (_) {
      throw const FormatException('Invalid puzzle FEN.');
    }

    final positions = <Position>[position];

    final sanMoves = <String>[];

    for (var i = 0; i < moves.length; i++) {
      final uci = moves[i].trim();

      try {
        final move = NormalMove.fromUci(uci);

        if (!position.isLegal(move)) {
          throw FormatException('Illegal puzzle move: $uci');
        }

        final (nextPosition, san) = position.makeSan(move);

        sanMoves.add(san);

        position = nextPosition;

        positions.add(position);
      } catch (_) {
        throw FormatException('Invalid puzzle move at index $i: $uci');
      }
    }

    return (
      positions: List<Position>.unmodifiable(positions),
      sanMoves: List<String>.unmodifiable(sanMoves),
    );
  }

  // ---------------------------------------------------------
  // CHESSBOARD
  // ---------------------------------------------------------

  GameData _buildGameData(int index) {
    final position = _positions[index];

    return GameData(
      fen: position.fen,
      lastMove: index == 0 ? null : NormalMove.fromUci(_moves[index - 1]),
      playerSide: PlayerSide.none,
      sideToMove: position.turn,
      validMoves: makeLegalMoves(position),
      kingSquareInCheck: position.isCheck
          ? position.board.kingOf(position.turn)
          : null,
    );
  }

  void _syncBoard({bool animate = false}) {
    if (_positions.isEmpty) return;

    final gameData = _buildGameData(_index);

    final controller = _board;

    if (controller == null) {
      _board = ChessboardController(game: gameData);

      return;
    }

    controller.updatePosition(gameData, animate: animate, resetPremove: true);
  }

  void _flipBoard() {
    if (!_canNavigate) return;

    setState(() {
      _orientation = _orientation == Side.white ? Side.black : Side.white;
    });
  }

  // ---------------------------------------------------------
  // MOVE NAVIGATION
  // ---------------------------------------------------------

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
        _error = 'Bulmaca konumu gösterilemedi.';
      });
    }
  }

  void _goToFirstMove() {
    _goToMove(0, animate: false);
  }

  void _goToPreviousMove() {
    _goToMove(_index - 1, animate: false);
  }

  void _goToNextMove() {
    _goToMove(_index + 1);
  }

  void _goToLastMove() {
    _goToMove(_moves.length, animate: false);
  }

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

  void _cancelPlaybackTimer() {
    _playbackTimer?.cancel();
    _playbackTimer = null;
  }

  void _pausePlayback() {
    _cancelPlaybackTimer();

    if (!mounted || !_isPlaying) return;

    setState(() {
      _isPlaying = false;
    });
  }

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

  // ---------------------------------------------------------
  // MOVE INFORMATION
  // ---------------------------------------------------------

  bool get _isFinished {
    return _moves.isNotEmpty && _index == _moves.length;
  }

  double get _progress {
    if (_moves.isEmpty) return 0;

    return (_index / _moves.length).clamp(0.0, 1.0).toDouble();
  }

  String get _currentMoveLabel {
    if (_index == 0) {
      return 'Başlangıç konumu';
    }

    if (_index > _sanMoves.length) {
      return '';
    }

    return 'Son hamle: ${_sanMoves[_index - 1]}';
  }

  String get _currentTurnLabel {
    if (_positions.isEmpty) return '';

    final position = _positions[_index];

    if (position.isCheckmate) {
      return 'Şah mat';
    }

    if (_isFinished) {
      return 'Çözüm tamamlandı';
    }

    final side = position.turn == Side.white ? 'Beyaz' : 'Siyah';

    return position.isCheck ? '$side şah altında' : 'Sıra: $side';
  }

  String _difficultyName(int rating) {
    if (rating <= 1000) return 'Kolay';
    if (rating <= 2000) return 'Orta';

    return 'Zor';
  }

  Color _difficultyColor(int rating) {
    if (rating <= 1000) return _green;
    if (rating <= 2000) return _gold;

    return _red;
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();

    final day = local.day.toString().padLeft(2, '0');

    final month = local.month.toString().padLeft(2, '0');

    return '$day.$month.${local.year}';
  }

  String _speedLabel(double speed) {
    if (speed == 1.0) return '1x';
    if (speed == 2.0) return '2x';

    return '${speed.toString().replaceAll('.', ',')}x';
  }

  // ---------------------------------------------------------
  // MAIN UI
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    final sessionChanged =
        _sessionInvalidated ||
        (_sessionGeneration != null &&
            (!auth.isLoggedIn ||
                auth.userId != _userId ||
                auth.sessionGeneration != _sessionGeneration));

    final data = _game;

    final canFlipBoard = !sessionChanged && _canNavigate;

    return Scaffold(
      backgroundColor: _background,

      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,

        title: const Text(
          'Çözümü İzle',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),

        actions: [
          IconButton(
            constraints: const BoxConstraints(
              minWidth: AppTheme.minimumTouchSize,
              minHeight: AppTheme.minimumTouchSize,
            ),
            onPressed: canFlipBoard ? _flipBoard : null,
            icon: const Icon(Icons.swap_vert),
            color: _gold,
            tooltip: 'Tahtayı çevir',
          ),

          const SizedBox(width: AppTheme.spacingSm),
        ],
      ),

      body: sessionChanged
          ? _buildSessionChangedState()
          : _loading
          ? _buildLoadingState()
          : _error != null
          ? _buildErrorState(_error!)
          : data == null || _board == null
          ? _buildErrorState('Çözüm bilgileri bulunamadı.')
          : _buildSolution(data),
    );
  }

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

  // ---------------------------------------------------------
  // PUZZLE HEADER
  // ---------------------------------------------------------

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
                    const Text(
                      'Bulmaca çözümü',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      'Bulmaca #${data.puzzleId}',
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
                label: 'Rating ${data.rating}',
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
                    ? 'Beyaz ile çözüm'
                    : 'Siyah ile çözüm',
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

  // ---------------------------------------------------------
  // BOARD UI
  // ---------------------------------------------------------

  Widget _buildBoard(double boardSize) {
    if (_board == null || _positions.isEmpty || boardSize <= 0) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        _buildBoardSideLabel(
          _orientation == Side.white ? Side.black : Side.white,
        ),

        const SizedBox(height: AppTheme.spacingSm),

        Center(
          child: SizedBox(
            width: boardSize,
            height: boardSize,

            child: AbsorbPointer(
              child: Chessboard(
                controller: _board!,
                size: boardSize,
                orientation: _orientation,

                onMove: (Move move, {bool? viaDragAndDrop}) {},
              ),
            ),
          ),
        ),

        const SizedBox(height: AppTheme.spacingSm),

        _buildBoardSideLabel(_orientation),
      ],
    );
  }

  Widget _buildBoardSideLabel(Side side) {
    final isWhite = side == Side.white;

    final isSolver = side == _solverSide;

    final isCurrentTurn =
        _positions.isNotEmpty &&
        _positions[_index].turn == side &&
        !_isFinished;

    return Row(
      children: [
        Container(
          width: 12,
          height: 12,

          decoration: BoxDecoration(
            color: isWhite ? Colors.white : const Color(0xFF252525),

            shape: BoxShape.circle,

            border: Border.all(color: AppTheme.textMutedColor),
          ),
        ),

        const SizedBox(width: AppTheme.spacingSm),

        Text(
          isWhite ? 'Beyaz' : 'Siyah',

          style: TextStyle(
            color: isCurrentTurn ? _gold : AppTheme.textSecondaryColor,

            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),

        if (isSolver) ...[
          const SizedBox(width: AppTheme.spacingSm),

          const Text(
            '· Çözen taraf',
            style: TextStyle(color: AppTheme.textMutedColor, fontSize: 11),
          ),
        ],

        const Spacer(),

        if (isCurrentTurn)
          Container(
            width: 7,
            height: 7,

            decoration: const BoxDecoration(
              color: _gold,
              shape: BoxShape.circle,
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------
  // PLAYBACK PANEL
  // ---------------------------------------------------------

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

              Text(
                '$_index / ${_moves.length}',

                style: const TextStyle(
                  color: AppTheme.textSecondaryColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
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
                '%$progressPercentage',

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
        semanticFormatterCallback: (value) =>
            '${value.round()} / ${_moves.length} hamle',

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
          tooltip: 'Başlangıç konumu',
          onPressed: canGoBack ? _goToFirstMove : null,
        ),

        _buildControlButton(
          icon: Icons.chevron_left,
          tooltip: 'Önceki hamle',
          onPressed: canGoBack ? _goToPreviousMove : null,
        ),

        _buildPlayButton(),

        _buildControlButton(
          icon: Icons.chevron_right,
          tooltip: 'Sonraki hamle',
          onPressed: canGoForward ? _goToNextMove : null,
        ),

        _buildControlButton(
          icon: Icons.last_page,
          tooltip: 'Son konum',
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
        ? 'Duraklat'
        : _isFinished
        ? 'Yeniden oynat'
        : 'Oynat';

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
        const Row(
          children: [
            Icon(Icons.speed, color: AppTheme.textMutedColor, size: 18),

            SizedBox(width: AppTheme.spacingSm),

            Text(
              'Oynatma hızı',

              style: TextStyle(
                color: AppTheme.textSecondaryColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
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

  // ---------------------------------------------------------
  // SAN MOVE LIST
  // ---------------------------------------------------------

  Widget _buildMoveList() {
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
              const Icon(Icons.format_list_numbered, color: _gold, size: 20),

              const SizedBox(width: AppTheme.spacingSm),

              const Expanded(
                child: Text(
                  'Hamle listesi',

                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              Text(
                '${_moves.length} hamle',

                style: const TextStyle(
                  color: AppTheme.textMutedColor,
                  fontSize: 12,
                ),
              ),
            ],
          ),

          const SizedBox(height: AppTheme.spacingMd),

          _buildMoveListHeader(),

          const SizedBox(height: AppTheme.spacingSm),

          _buildInitialPositionTile(),

          const SizedBox(height: AppTheme.spacingSm),

          ..._buildMoveRows(),
        ],
      ),
    );
  }

  Widget _buildMoveListHeader() {
    return const Row(
      children: [
        SizedBox(
          width: 36,
          child: Text(
            'No',
            style: TextStyle(color: AppTheme.textMutedColor, fontSize: 11),
          ),
        ),

        Expanded(
          child: Text(
            'Beyaz',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.textSecondaryColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        SizedBox(width: AppTheme.spacingSm),

        Expanded(
          child: Text(
            'Siyah',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.textSecondaryColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInitialPositionTile() {
    final selected = _index == 0;

    return Material(
      color: selected ? _gold.withValues(alpha: 0.12) : _tile,

      borderRadius: BorderRadius.circular(AppTheme.smallRadius),

      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.smallRadius),

        onTap: _canNavigate ? _goToFirstMove : null,

        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),

          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.smallRadius),

            border: Border.all(color: selected ? _gold : Colors.transparent),
          ),

          child: Row(
            children: [
              Icon(
                Icons.flag_outlined,
                size: 16,

                color: selected ? _gold : AppTheme.textMutedColor,
              ),

              const SizedBox(width: AppTheme.spacingSm),

              Expanded(
                child: Text(
                  'Başlangıç konumu',

                  style: TextStyle(
                    fontSize: 12,

                    color: selected ? _gold : AppTheme.textSecondaryColor,

                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),

              if (selected)
                const Icon(Icons.check_circle_outline, size: 16, color: _gold),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildMoveRows() {
    if (_positions.isEmpty || _sanMoves.isEmpty) {
      return const [];
    }

    final rows = <Widget>[];

    var i = 0;
    var rowNumber = 1;

    while (i < _sanMoves.length) {
      int? whiteMoveIndex;
      int? blackMoveIndex;

      final side = _positions[i].turn;

      if (side == Side.white) {
        whiteMoveIndex = i;

        i++;

        if (i < _sanMoves.length && _positions[i].turn == Side.black) {
          blackMoveIndex = i;

          i++;
        }
      } else {
        blackMoveIndex = i;

        i++;
      }

      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 6),

          child: Row(
            children: [
              SizedBox(
                width: 36,

                child: Text(
                  '$rowNumber.',

                  style: const TextStyle(
                    color: AppTheme.textMutedColor,
                    fontSize: 12,
                  ),
                ),
              ),

              Expanded(child: _buildMoveTile(whiteMoveIndex)),

              const SizedBox(width: AppTheme.spacingSm),

              Expanded(child: _buildMoveTile(blackMoveIndex)),
            ],
          ),
        ),
      );

      rowNumber++;
    }

    return rows;
  }

  Widget _buildMoveTile(int? moveIndex) {
    if (moveIndex == null) {
      return Container(
        constraints: const BoxConstraints(minHeight: AppTheme.minimumTouchSize),

        alignment: Alignment.center,

        decoration: BoxDecoration(
          color: _tile.withValues(alpha: 0.45),

          borderRadius: BorderRadius.circular(AppTheme.smallRadius),
        ),

        child: const Text('—', style: TextStyle(color: Colors.white24)),
      );
    }

    final targetIndex = moveIndex + 1;

    final selected = _index == targetIndex;

    final played = _index >= targetIndex;

    final isSolverMove = _positions[moveIndex].turn == _solverSide;

    return Material(
      color: selected ? _gold : _tile,

      borderRadius: BorderRadius.circular(AppTheme.smallRadius),

      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.smallRadius),

        onTap: _canNavigate
            ? () => _goToMove(targetIndex, animate: false)
            : null,

        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppTheme.minimumTouchSize,
          ),

          padding: const EdgeInsets.symmetric(horizontal: 8),

          alignment: Alignment.center,

          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,

            children: [
              if (isSolverMove) ...[
                Container(
                  width: 5,
                  height: 5,

                  decoration: BoxDecoration(
                    color: selected ? _background : _gold,

                    shape: BoxShape.circle,
                  ),
                ),

                const SizedBox(width: 6),
              ],

              Flexible(
                child: Text(
                  _sanMoves[moveIndex],

                  overflow: TextOverflow.ellipsis,

                  style: TextStyle(
                    color: selected
                        ? _background
                        : played
                        ? Colors.white
                        : AppTheme.textMutedColor,

                    fontSize: 14,

                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // PUZZLE THEMES
  // ---------------------------------------------------------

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
          const Row(
            children: [
              Icon(Icons.sell_outlined, color: _gold, size: 18),

              SizedBox(width: AppTheme.spacingSm),

              Text(
                'Bulmaca temaları',

                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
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
                    _formatTheme(theme),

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

  String _formatTheme(String theme) {
    const translations = <String, String>{
      'advantage': 'Avantaj',
      'anastasiaMate': 'Anastasia matı',
      'arabianMate': 'Arap matı',
      'attackingF2F7': 'f2/f7 saldırısı',
      'attraction': 'Çekme',
      'backRankMate': 'Arka sıra matı',
      'bishopEndgame': 'Fil oyun sonu',
      'bodenMate': 'Boden matı',
      'capturingDefender': 'Savunucuyu alma',
      'castling': 'Rok',
      'clearance': 'Alan boşaltma',
      'crushing': 'Ezici avantaj',
      'defensiveMove': 'Savunma hamlesi',
      'deflection': 'Saptırma',
      'discoveredAttack': 'Açarak saldırı',
      'doubleCheck': 'Çifte şah',
      'dovetailMate': 'Kırlangıç kuyruğu matı',
      'enPassant': 'Geçerken alma',
      'endgame': 'Oyun sonu',
      'equality': 'Eşitlik',
      'exposedKing': 'Açıkta kalan şah',
      'fork': 'Çatal',
      'hangingPiece': 'Savunmasız taş',
      'hookMate': 'Kanca matı',
      'interference': 'Araya girme',
      'intermezzo': 'Ara hamle',
      'kingsideAttack': 'Şah kanadı saldırısı',
      'knightEndgame': 'At oyun sonu',
      'long': 'Uzun çözüm',
      'master': 'Usta oyunu',
      'masterVsMaster': 'Ustalar arası oyun',
      'mate': 'Mat',
      'mateIn1': '1 hamlede mat',
      'mateIn2': '2 hamlede mat',
      'mateIn3': '3 hamlede mat',
      'mateIn4': '4 hamlede mat',
      'mateIn5': '5 veya daha fazla hamlede mat',
      'middlegame': 'Oyun ortası',
      'oneMove': 'Tek hamle',
      'opening': 'Açılış',
      'pawnEndgame': 'Piyon oyun sonu',
      'pin': 'Açmaz',
      'promotion': 'Terfi',
      'queenEndgame': 'Vezir oyun sonu',
      'queenRookEndgame': 'Vezir ve kale oyun sonu',
      'queensideAttack': 'Vezir kanadı saldırısı',
      'quietMove': 'Sessiz hamle',
      'rookEndgame': 'Kale oyun sonu',
      'sacrifice': 'Feda',
      'short': 'Kısa çözüm',
      'skewer': 'Şiş',
      'smotheredMate': 'Boğmaca matı',
      'superGM': 'Süper büyükusta oyunu',
      'trappedPiece': 'Sıkışmış taş',
      'underPromotion': 'Eksik terfi',
      'veryLong': 'Çok uzun çözüm',
      'xRayAttack': 'Röntgen saldırısı',
      'zugzwang': 'Zugzwang',
    };

    return translations[theme] ?? theme;
  }

  // ---------------------------------------------------------
  // INFORMATION NOTE
  // ---------------------------------------------------------

  Widget _buildInformationNote() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMd),

      decoration: BoxDecoration(
        color: _gold.withValues(alpha: 0.05),

        borderRadius: BorderRadius.circular(AppTheme.mediumRadius),

        border: Border.all(color: _gold.withValues(alpha: 0.15)),
      ),

      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(Icons.info_outline, color: _gold, size: 18),

          SizedBox(width: 10),

          Expanded(
            child: Text(
              'Bu ekran bulmacanın doğru çözüm '
              'dizisini gösterir. Oynatma işlemi '
              'puanınızı, XP miktarınızı veya '
              'çözüm geçmişinizi değiştirmez.',

              style: TextStyle(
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

  // ---------------------------------------------------------
  // LOADING STATE
  // ---------------------------------------------------------

  Widget _buildLoadingState() {
    return _buildStateLayout(
      const ProfileLoadingState(title: 'Bulmaca çözümü hazırlanıyor...'),
    );
  }

  Widget _buildErrorState(String message) {
    if (_notFound) {
      return _buildStateLayout(
        ProfileEmptyState(
          title: 'Çözüm bulunamadı',
          message: message,
          icon: Icons.history,
          actionLabel: 'Geri Dön',
          actionIcon: Icons.arrow_back,
          onAction: () => Navigator.of(context).pop(),
        ),
      );
    }

    return _buildStateLayout(
      ProfileErrorState(
        title: 'Çözüm yüklenemedi',
        message: message,
        isRetrying: _loading,
        onRetry: () {
          if (!_loading && !_sessionInvalidated) {
            unawaited(_load());
          }
        },
      ),
    );
  }

  Widget _buildSessionChangedState() {
    return _buildStateLayout(
      ProfileEmptyState(
        icon: Icons.lock_outline,
        title: 'Oturum değişti',
        message: 'Oturumunuz değişti. Çözüm geçmişini yeniden açın.',
        actionIcon: Icons.arrow_back,
        actionLabel: 'Geri Dön',
        onAction: () => Navigator.of(context).pop(),
      ),
    );
  }

  Widget _buildStateLayout(Widget child) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingXl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: child,
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // DISPOSE
  // ---------------------------------------------------------

  @override
  void dispose() {
    _requestGeneration++;

    WidgetsBinding.instance.removeObserver(this);

    _authProvider?.removeListener(_handleAuthChanged);

    _authProvider = null;

    _cancelPlaybackTimer();

    _cancelToken?.cancel('Watch page disposed');

    _cancelToken = null;

    _board?.dispose();
    _board = null;

    super.dispose();
  }
}
