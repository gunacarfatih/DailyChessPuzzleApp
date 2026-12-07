
part of '../profile_watch_page.dart';

abstract class _ProfileWatchBase extends State<ProfileWatchPage>
    with WidgetsBindingObserver {
  AppLocalizations get _l10n => AppLocalizations.of(context);

  // ---------------------------------------------------------
  // GAME STATE
  // ---------------------------------------------------------

  ProfileWatchData? _game;

  String Function(AppLocalizations)? _error;

  bool _notFound = false;
  bool _loading = true;
  bool _sessionInvalidated = false;

  List<String> _moves = const [];
  List<String> _sanMoves = const [];
  List<Position> _positions = const [];

  int _index = 0;

  // ---------------------------------------------------------
  // SESSION STATE
  // ---------------------------------------------------------

  int _requestGeneration = 0;

  int? _sessionGeneration;
  int? _userId;

  AuthProvider? _authProvider;
  CancelToken? _cancelToken;

  // ---------------------------------------------------------
  // BOARD STATE
  // ---------------------------------------------------------

  ChessboardController? _board;

  Side _orientation = Side.white;
  Side _solverSide = Side.white;

  // ---------------------------------------------------------
  // PLAYBACK STATE
  // ---------------------------------------------------------

  Timer? _playbackTimer;

  bool _isPlaying = false;

  double _playbackSpeed = 1.0;

  bool _appIsActive = true;

  // ---------------------------------------------------------
  // SESSION CONTRACTS
  // ---------------------------------------------------------

  bool get _hasCurrentSession;

  bool _isCurrentRequest(int generation);

  bool get _canNavigate;

  void _handleAuthChanged();

  Future<void> _load();

  // ---------------------------------------------------------
  // BOARD CONTRACTS
  // ---------------------------------------------------------

  ({List<Position> positions, List<String> sanMoves}) _buildPositions(
      String fen,
      List<String> moves,
      );

  void _syncBoard({bool animate = false});

  void _goToMove(
      int target, {
        bool animate = true,
      });

  void _goToFirstMove();

  void _goToPreviousMove();

  void _goToNextMove();

  void _goToLastMove();

  void _seekToMove(double value);

  // ---------------------------------------------------------
  // PLAYBACK CONTRACTS
  // ---------------------------------------------------------

  void _cancelPlaybackTimer();

  void _pausePlayback();

  void _togglePlayback();

  void _setPlaybackSpeed(double speed);

  bool get _isFinished;

  double get _progress;

  String get _currentMoveLabel;

  String get _currentTurnLabel;

  // ---------------------------------------------------------
  // FORMATTING CONTRACTS
  // ---------------------------------------------------------

  String _difficultyName(int rating);

  Color _difficultyColor(int rating);

  String _formatDate(DateTime date);

  String _speedLabel(double speed);

  // ---------------------------------------------------------
  // UI CONTRACTS
  // ---------------------------------------------------------

  Widget _buildPuzzleHeader(ProfileWatchData data);

  Widget _buildBoard(double boardSize);

  Widget _buildPlaybackPanel();

  Widget _buildMoveList();

  Widget _buildThemes(ProfileWatchData data);

  Widget _buildInformationNote();
}
