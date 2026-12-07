
import '../../../core/localization/chess_theme_localizer.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../core/localization/api_error_localizer.dart';
import '../../../core/localization/app_formatters.dart';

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

part 'watch/watch_state.dart';
part 'watch/watch_session.dart';
part 'watch/watch_loader.dart';
part 'watch/watch_positions.dart';
part 'watch/watch_board.dart';
part 'watch/watch_playback.dart';
part 'watch/watch_formatters.dart';
part 'watch/watch_content.dart';
part 'watch/watch_header.dart';
part 'watch/watch_board_view.dart';
part 'watch/watch_playback_panel.dart';
part 'watch/watch_move_list.dart';
part 'watch/watch_themes.dart';
part 'watch/watch_states.dart';

const Color _gold = AppTheme.profileGoldColor;
const Color _background = AppTheme.profileBackgroundColor;
const Color _surface = AppTheme.profileSurfaceColor;
const Color _tile = AppTheme.profileTileColor;
const Color _border = AppTheme.profileBorderColor;
const Color _green = AppTheme.successColor;
const Color _red = AppTheme.errorColor;
const int _basePlaybackMilliseconds = 1000;
const List<double> _playbackSpeeds = [0.5, 1.0, 1.5, 2.0];

class ProfileWatchPage extends StatefulWidget {
  const ProfileWatchPage({super.key, required this.attemptId});

  final int attemptId;

  @override
  State<ProfileWatchPage> createState() => _ProfileWatchPageState();
}

class _ProfileWatchPageState extends _ProfileWatchBase
    with
        _WatchSession,
        _WatchLoader,
        _WatchPositions,
        _WatchBoard,
        _WatchPlayback,
        _WatchFormatters,
        _WatchContent,
        _WatchHeader,
        _WatchBoardView,
        _WatchPlaybackPanel,
        _WatchMoveList,
        _WatchThemes,
        _WatchStates {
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

        title: Text(
          _l10n.watchSolution,
          style: const TextStyle(fontWeight: FontWeight.w600),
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
            tooltip: _l10n.flipBoard,
          ),

          const SizedBox(width: AppTheme.spacingSm),
        ],
      ),

      body: sessionChanged
          ? _buildSessionChangedState()
          : _loading
          ? _buildLoadingState()
          : _error != null
          ? _buildErrorState(_error!(AppLocalizations.of(context)))
          : data == null || _board == null
          ? _buildErrorState(AppLocalizations.of(context).watchDataNotFound)
          : _buildSolution(data),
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
