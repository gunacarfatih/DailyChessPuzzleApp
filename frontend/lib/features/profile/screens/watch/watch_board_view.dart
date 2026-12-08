part of '../profile_watch_page.dart';

mixin _WatchBoardView on _ProfileWatchBase {
  // ---------------------------------------------------------
  // BOARD UI
  // ---------------------------------------------------------

  @override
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

        Flexible(
          child: Text(
            isWhite ? _l10n.whiteSide : _l10n.blackSide,

            style: TextStyle(
              color: isCurrentTurn ? _gold : AppTheme.textSecondaryColor,

              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        if (isSolver) ...[
          const SizedBox(width: AppTheme.spacingSm),

          Text(
            '· ${_l10n.solverSide}',
            style: const TextStyle(
              color: AppTheme.textMutedColor,
              fontSize: 11,
            ),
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
}
