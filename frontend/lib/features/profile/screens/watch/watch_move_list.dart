part of '../profile_watch_page.dart';

mixin _WatchMoveList on _ProfileWatchBase {
  // ---------------------------------------------------------
  // SAN MOVE LIST
  // ---------------------------------------------------------

  @override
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

              Expanded(
                child: Text(
                  _l10n.moveList,

                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              Text(
                AppFormatters.formatNumbersInText(
                  _l10n.moveCount(_moves.length),
                  [_moves.length],
                  Localizations.localeOf(context),
                ),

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
    return Row(
      children: [
        SizedBox(
          width: MediaQuery.textScalerOf(context)
              .scale(36)
              .clamp(36.0, 72.0)
              .toDouble(),
          child: Text(
            _l10n.moveNumberHeader,
            style: const TextStyle(
              color: AppTheme.textMutedColor,
              fontSize: 11,
            ),
          ),
        ),

        Expanded(
          child: Text(
            _l10n.whiteSide,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textSecondaryColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        const SizedBox(width: AppTheme.spacingSm),

        Expanded(
          child: Text(
            _l10n.blackSide,
            textAlign: TextAlign.center,
            style: const TextStyle(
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
                  _l10n.initialPosition,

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
                width: MediaQuery.textScalerOf(context)
                    .scale(36)
                    .clamp(36.0, 72.0)
                    .toDouble(),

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
}
