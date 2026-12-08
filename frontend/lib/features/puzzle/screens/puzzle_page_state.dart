part of 'puzzle_page.dart';

const Color _background = Color(0xFF101A17);
const Color _surface = Color(0xFF1B2923);
const Color _primary = Color(0xFFB7D7A8);
const Color _secondary = Color(0xFFD6B46A);

const int _bonusDurationSeconds = 300;

const _completionDuration = Duration(milliseconds: 1000);
const _opponentReplyDelay = Duration(milliseconds: 150);
const _opponentAnimationDelay = Duration(milliseconds: 200);
const _wrongMoveMessageDuration = Duration(milliseconds: 1000);
const _wrongMoveDuration = Duration(milliseconds: 200);
const _playerMoveDuration = Duration(milliseconds: 150);

const _wrongMoveColor = Color(0xFFD32F2F);

abstract class _PuzzlePageBase extends State<PuzzlePage> {
  String _failureMessage(ApiFailure failure) =>
      ApiErrorLocalizer.message(AppLocalizations.of(context), failure);

  late final PuzzleApiService _puzzleApiService =
      widget.puzzleApiService ?? PuzzleApiService();

  late final ClientIdStorage _clientIdStorage =
      widget.clientIdStorage ?? ClientIdStorage();

  // Hesap veya bulmaca oturumu değiştiğinde artırılır.
  // Önceki oturumlardan dönen asenkron cevaplar böylece geçersiz olur.
  int _puzzleGeneration = 0;

  final Random _operationRandom = Random.secure();

  final Map<String, String> _pendingOperationIds = {};

  String _newOperationId() {
    final bytes = List<int>.generate(16, (_) => _operationRandom.nextInt(256));

    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }

  bool _isUncertainOperationError(DioException error) =>
      error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.sendTimeout ||
      error.type == DioExceptionType.receiveTimeout ||
      error.type == DioExceptionType.connectionError ||
      (error.response?.statusCode ?? 0) >= 500;

  Future<T> _sendOperation<T>(
    String key,
    int generation,
    Future<T> Function(String operationId) send,
  ) async {
    final operationId = _pendingOperationIds.putIfAbsent(key, _newOperationId);

    try {
      T result;

      try {
        result = await send(operationId);
      } on DioException catch (error) {
        if (!_isUncertainOperationError(error) ||
            !_isCurrentGeneration(generation)) {
          rethrow;
        }

        result = await send(operationId);
      }

      if (_pendingOperationIds[key] == operationId) {
        _pendingOperationIds.remove(key);
      }

      return result;
    } on DioException catch (error) {
      if (!_isUncertainOperationError(error) &&
          _pendingOperationIds[key] == operationId) {
        _pendingOperationIds.remove(key);
      }

      rethrow;
    }
  }

  int? _puzzleAuthGeneration;
  int? _puzzleUserId;
  bool _puzzleSessionAuthenticated = false;

  void _bindPuzzleSession(AuthProvider authProvider) {
    _puzzleAuthGeneration = authProvider.sessionGeneration;
    _puzzleUserId = authProvider.userId;
    _puzzleSessionAuthenticated = authProvider.isLoggedIn;
  }

  bool _isCurrentGeneration(int generation) {
    if (!mounted || generation != _puzzleGeneration) {
      return false;
    }

    final authProvider = context.read<AuthProvider>();

    return _puzzleAuthGeneration == authProvider.sessionGeneration &&
        _puzzleUserId == authProvider.userId &&
        _puzzleSessionAuthenticated == authProvider.isLoggedIn;
  }

  // ---------------------------------------------------------
  // GÜNLÜK BULMACA
  // ---------------------------------------------------------

  bool _isLoading = true;
  bool _isSolved = false;
  bool _isSubmitting = false;
  bool _hasSubmitted = false;
  bool _isReplay = false;
  bool _usedHint = false;
  int _hintCount = 0;
  bool _serverCanUseHint = false;
  bool _isScoreDepleted = false;
  String? _hintToSquare;
  bool _hasStarted = false;
  bool _isAuthenticated = false;
  bool _showCompletionAnimation = false;

  _PuzzleFeedbackKind _feedbackKind = _PuzzleFeedbackKind.info;

  _PuzzleFeedbackKind _bonusFeedbackKind = _PuzzleFeedbackKind.info;

  ApiFailure? _errorMessage;
  ApiFailure? _submissionError;

  String? _hintSquare;

  _PuzzleFeedbackMessage _feedback = (l10n) => l10n.puzzleLoading;

  Puzzle? _puzzle;

  Position? _position;
  Position? _startingPosition;

  ChessboardController? _controller;

  Move? _lastMove;

  bool _playingReply = false;
  bool _bonusSaveFailed = false;

  final _clockTick = ValueNotifier<int>(0);

  Square? _wrongMoveTarget;

  bool _wrongMoveMessageVisible = false;

  Timer? _wrongMoveMessageTimer;

  Timer? _timer;
  bool _isDailyStatusChecking = false;
  bool _isBonusStatusChecking = false;

  final Stopwatch _dailyElapsedClock = Stopwatch();

  int _dailyElapsedAtSync = 0;

  int _nextMoveIndex = 0;
  int _elapsedSeconds = 0;
  int _wrongMoves = 0;

  // Her günlük çözüm oturumunun kendine ait ID ve puanı vardır.
  int? _sessionId;
  double? _sessionScore;

  // İlk başarılı günlük çözümün liderlik tablosuna kaydedilen puanı.
  double? _acceptedScore;

  // ---------------------------------------------------------
  // BONUS BULMACA
  // ---------------------------------------------------------

  BonusPuzzle? _bonusPuzzle;

  bool _isBonusMode = false;
  bool _isBonusLoading = false;
  bool _isBonusSubmitting = false;
  bool _isBonusCompleted = false;
  bool _isBonusExpired = false;
  bool _isBonusStarted = false;
  bool _isBonusEligible = false;
  bool _showBonusCompletionAnimation = false;

  ApiFailure? _bonusError;

  String? _bonusHintSquare;

  bool _bonusHintUsed = false;
  int _bonusHintCount = 0;
  bool _serverCanUseBonusHint = false;
  bool _isBonusScoreDepleted = false;
  String? _bonusHintToSquare;

  _PuzzleFeedbackMessage _bonusFeedback = (l10n) => l10n.bonusPreparing;

  Position? _bonusPosition;
  Position? _bonusStartingPosition;

  Move? _bonusLastMove;

  Timer? _bonusTimer;

  int _bonusRemainingSeconds = _bonusDurationSeconds;
  int _bonusWrongMoves = 0;
  int _bonusNextMoveIndex = 0;

  double? _bonusScore;

  // ---------------------------------------------------------
  // GETTERS
  // ---------------------------------------------------------

  Side get _playerSide => _startingPosition?.turn ?? Side.white;

  Side get _bonusPlayerSide => _bonusStartingPosition?.turn ?? Side.white;

  bool get _canUseHint {
    final position = _position;

    return _hasStarted &&
        !_isLoading &&
        !_isSolved &&
        !_isSubmitting &&
        !_isDailyStatusChecking &&
        _serverCanUseHint &&
        !_isScoreDepleted &&
        !_playingReply &&
        _sessionId != null &&
        position != null &&
        position.turn == _playerSide;
  }

  bool get _canUseBonusHint {
    final bonus = _bonusPuzzle;
    final position = _bonusPosition;

    return _isAuthenticated &&
        _isBonusMode &&
        _isBonusStarted &&
        !_isBonusLoading &&
        !_isBonusSubmitting &&
        !_isBonusCompleted &&
        !_isBonusExpired &&
        _bonusRemainingSeconds > 0 &&
        bonus != null &&
        !_isBonusStatusChecking &&
        _serverCanUseBonusHint &&
        !_isBonusScoreDepleted &&
        !_playingReply &&
        position != null &&
        position.turn == _bonusPlayerSide;
  }

  bool get _canResetDaily =>
      _puzzle != null &&
      !_isBonusMode &&
      _isCurrentGeneration(_puzzleGeneration) &&
      (!_isAuthenticated || _hasSubmitted);

  bool _reloadOnEntry = false;

  int? _resettableSessionId;

  // ---------------------------------------------------------
  // ABSTRACT METHOD CONTRACTS
  // ---------------------------------------------------------

  void _clearWrongMoveHighlight();

  void _showWrongMoveHighlight(Square target);

  Widget _buildWrongMoveHighlight(double boardSize, Side orientation);

  Widget _buildHintHighlight(
    double boardSize,
    Side orientation,
    String? hint,
    String? target,
  );

  Widget _buildTurnStatus({required bool bonus});

  Widget _clockWidget(Widget Function() build);

  Position _buildPositionFromPlayedMoves(String fen, List<String> playedMoves);

  Position _positionAfterFirstMove(String fen, List<String> playedMoves);

  Move? _lastPlayedMove(List<String> playedMoves);

  String _formatTime(int seconds);

  Future<void> _refreshLeaderboardSafely({int? generation});

  Future<void> _refreshProfileSafely({required int generation});

  Future<void> _loadTodayPuzzle({bool resetExisting = false});

  Future<void> _startPuzzle();

  Future<void> _onMove(Move move, {bool? viaDragAndDrop});

  Future<void> _useHint();

  void _startTimer();

  void _stopTimer();

  void _startBonusTimer();

  void _stopBonusTimer();

  Future<void> _checkBonusSessionStatus(int generation);

  void _applyDailyScoreDepletion();

  GameData _buildGame(Position position);

  Future<void> _previewMove(Position position, Move move);

  Future<void> _returnWrongMove(
    Position position,
    Move move,
    Future<void> arrival,
    int generation,
  );

  GameData _buildBonusGame(Position position);

  Future<void> _loadBonusStatus();

  Future<void> _startBonusPuzzle();

  Future<void> _beginBonusPuzzle();

  Future<void> _onBonusMove(Move move);

  Future<void> _useBonusHint();

  Future<void> _finishBonusPuzzle({required int generation});

  void _returnToDailyPuzzle();

  Widget _buildBonusStartOverlay();

  Widget _buildStartOverlay();

  Widget _buildPuzzleInfo();

  Widget _buildMiniStatistic({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  });

  Widget _buildBonusResultBody();

  Widget _buildResultBody();

  Widget _buildErrorState();
}
