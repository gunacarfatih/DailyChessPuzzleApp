import { signal } from '@angular/core';
import { TranslocoPipe } from '@jsverse/transloco';
import {
  Component,
  ElementRef,
  DestroyRef,
  afterRenderEffect,
  computed,
  effect,
  inject,
  input,
  output,
  viewChild,
} from '@angular/core';

import type { Square } from 'chess.js';

import {
  COLOR,
  INPUT_EVENT_TYPE,
  type MoveInputEvent,
} from 'cm-chessboard/src/Chessboard.js';

import {
  MARKER_TYPE,
} from 'cm-chessboard/src/extensions/markers/Markers.js';

import {
  ARROW_TYPE,
} from 'cm-chessboard/src/extensions/arrows/Arrows.js';

import {
  PROMOTION_DIALOG_RESULT_TYPE,
} from 'cm-chessboard/src/extensions/promotion-dialog/PromotionDialog.js';

import { ChessEngine } from '../../../core/chess/chess-engine';

import {
  PREVIEW_POSITION,
  positionToFen,
} from '../../../core/chess/board-position';

import {
  findKingSquare,
  parseBoardMove,
} from '../../../core/chess/board-overlays';

import {
  CHESSBOARD_RENDERER,
  type ChessboardRenderer,
} from './chessboard-renderer';

@Component({
  selector: 'app-chessboard',
  host: {
    '[attr.data-input-ready]': 'inputReady',
  },
  imports: [TranslocoPipe],
  templateUrl: './chessboard.html',
  styleUrl: './chessboard.scss',
})
export class Chessboard {
  private readonly destroyRef = inject(DestroyRef);

  private readonly createRenderer =
    inject(CHESSBOARD_RENDERER);

  private readonly container =
    viewChild.required<ElementRef<HTMLElement>>('container');

  readonly position =
    input<Readonly<Record<string, string>>>(PREVIEW_POSITION);

  readonly result = input<'solved' | 'wrong' | 'correct' | null>(null);
  readonly resultKey = input('');
  readonly mark = signal<boolean | null>(null);

  readonly fen = input<string | null>(null);
  readonly flipped = input(false);
  readonly interactive = input(false);
  readonly disabled = input(false);

  readonly showLegalMoves = input(true);
  readonly showCheck = input(true);
  readonly showTurnIndicator = input(false);

  protected readonly turnColor = computed(() => {
    const fen = this.fen();
    return fen && ChessEngine.isValidFen(fen) ? new ChessEngine(fen).turn : null;
  });

  readonly lastMove = input<string | null>(null);
  readonly hintMove = input<string | null>(null);

  readonly moveRequested = output<string>();
  readonly boardTouched = output<void>();

  protected readonly invalidPosition = computed(() => {
    const fen = this.fen();

    return fen !== null && !ChessEngine.isValidFen(fen);
  });

  private readonly boardPosition = computed(() => {
    const fen = this.fen();

    if (fen !== null) {
      return ChessEngine.isValidFen(fen)
        ? fen
        : '8/8/8/8/8/8/8/8';
    }

    return positionToFen(this.position());
  });

  private board: ChessboardRenderer | null = null;
  private engine: ChessEngine | null = null;

  private previousPosition: string | null = null;
  private previousOrientation: 'w' | 'b' | null = null;

  private previousInputEnabled = false;

  private destroyed = false;
  private readonly updating = signal(false);
  private updateGeneration = 0;
  private promotionPending = false;
  private promotionGeneration = 0;

  constructor() {
    effect(onCleanup => {
      this.resultKey();
      const result = this.result();
      this.mark.set(result === null ? null : result !== 'wrong');
      if (result === 'correct' || result === 'wrong') {
        const timer = setTimeout(() => this.mark.set(null), 350);
        onCleanup(() => clearTimeout(timer));
      }
    });

    afterRenderEffect(() => {
      const position = this.boardPosition();
      const fen = this.fen();

      const orientation = this.flipped()
        ? COLOR.black
        : COLOR.white;

      const enabled =
        this.interactive() &&
        !this.disabled() &&
        fen !== null &&
        !this.invalidPosition();

      const lastMove = this.lastMove();
      const hintMove = this.hintMove();
      const showCheck = this.showCheck();
      const showLegalMoves = this.showLegalMoves();

      const element = this.container().nativeElement;

      if (this.destroyed) {
        return;
      }

      if (!this.board) {
        this.board = this.createRenderer(element, {
          position,
          orientation,
          responsive: true,
          assetsUrl: 'assets/chessboard/',
          style: {
            cssClass: 'green',
            showCoordinates: true,
            animationDuration: 200,
            pieces: {
              file: 'pieces/standard.svg',
              tileSize: 40,
            },
          },
        });

        this.previousPosition = position;
        this.previousOrientation = orientation;
      }

      const positionChanged =
        this.previousPosition !== position;

      const orientationChanged =
        this.previousOrientation !== orientation;

      if (
        positionChanged ||
        orientationChanged ||
        this.previousInputEnabled !== enabled
      ) {
        this.promotionGeneration++;
        this.clearSelection();
      }

      this.engine =
        fen && ChessEngine.isValidFen(fen)
          ? new ChessEngine(fen)
          : null;

      if (positionChanged || orientationChanged) {
        this.updateBoard(position, orientation);
      }

      if (enabled !== this.previousInputEnabled) {
        if (enabled) {
          this.board.enableMoveInput(
            event => this.handleInput(event),
          );
        } else {
          this.board.disableMoveInput();
        }

        this.previousInputEnabled = enabled;
      }

      if (!showLegalMoves) {
        this.board.removeLegalMovesMarkers();
      }

      this.renderOverlays(lastMove, hintMove, showCheck);
    });

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;
      this.updateGeneration++;
      this.promotionGeneration++;

      this.board?.destroy();
      this.board = null;
      this.engine = null;
    });
  }

  private updateBoard(
    _position: string,
    _orientation: 'w' | 'b',
  ): void {
    const board = this.board;

    if (!board || this.updating()) {
      return;
    }

    this.updating.set(true);

    const generation = ++this.updateGeneration;

    const synchronize = async (): Promise<void> => {
      while (!this.destroyed && this.board === board) {
        const targetPosition = this.boardPosition();

        const targetOrientation = this.flipped()
          ? COLOR.black
          : COLOR.white;

        if (this.previousPosition !== targetPosition) {
          await board.setPosition(targetPosition, true);

          if (this.destroyed) {
            return;
          }

          this.previousPosition = targetPosition;
        }

        if (this.previousOrientation !== targetOrientation) {
          await board.setOrientation(targetOrientation);

          if (this.destroyed) {
            return;
          }

          this.previousOrientation = targetOrientation;
        }

        if (
          this.previousPosition === this.boardPosition() &&
          this.previousOrientation === (
            this.flipped() ? COLOR.black : COLOR.white
          )
        ) {
          return;
        }
      }
    };

    void synchronize()
      .catch(() => {
        // Keep the previous snapshot on renderer failure.
      })
      .finally(() => {
        if (
          !this.destroyed &&
          generation === this.updateGeneration
        ) {
          this.updating.set(false);
        }
      });
  }

  async animatePositions(
    positions: readonly string[],
    isCurrent: () => boolean = () => true,
    commitPosition?: () => void,
  ): Promise<void> {
    const board = this.board;

    if (
      !board ||
      this.destroyed ||
      this.updating() ||
      positions.length === 0 ||
      positions.some(fen => !ChessEngine.isValidFen(fen))
    ) {
      return;
    }

    this.updating.set(true);
    this.clearSelection();

    const generation = ++this.updateGeneration;

    try {
      for (const position of positions) {
        if (
          this.destroyed ||
          this.board !== board ||
          !isCurrent()
        ) {
          break;
        }

        await board.setPosition(position, true);

        if (this.destroyed || this.board !== board) {
          return;
        }

        this.previousPosition = position;
      }
    } catch {
      // The authoritative position is restored below.
    } finally {
      if (
        !this.destroyed &&
        this.board === board &&
        generation === this.updateGeneration
      ) {
        this.updating.set(false);

        // Rush and Practice publish the authoritative FEN on the next render.
        // Synchronizing against the old input here would replay both moves.
        if (commitPosition && isCurrent()) {
          commitPosition();
          return;
        }
        this.updateBoard(
          this.boardPosition(),
          this.flipped() ? COLOR.black : COLOR.white,
        );
      }
    }
  }

  private renderOverlays(
    lastMove: string | null,
    hintMove: string | null,
    showCheck: boolean,
  ): void {
    const board = this.board;

    if (!board) {
      return;
    }

    board.removeMarkers(MARKER_TYPE.square);
    board.removeMarkers(MARKER_TYPE.frameDanger);
    board.removeArrows(ARROW_TYPE.warning);

    const last = parseBoardMove(lastMove);

    if (last) {
      board.addMarker(MARKER_TYPE.square, last.from);
      board.addMarker(MARKER_TYPE.square, last.to);
    }

    const hint = parseBoardMove(hintMove);

    if (hint) {
      board.addArrow(
        ARROW_TYPE.warning,
        hint.from,
        hint.to,
      );
    }

    const engine = this.engine;

    if (showCheck && engine?.status.isCheck) {
      const king = findKingSquare(
        engine.fen,
        engine.turn,
      );

      if (king) {
        board.addMarker(MARKER_TYPE.frameDanger, king);
      }
    }
  }

    get inputReady(): boolean {
    return (
      this.board !== null &&
      this.engine !== null &&
      !this.destroyed &&
      this.interactive() &&
      !this.disabled() &&
      !this.updating() &&
      !this.promotionPending
    );
  }

  private clearSelection(): void {
    this.board?.removeMarkers(MARKER_TYPE.framePrimary);
    this.board?.removeLegalMovesMarkers();
  }

  protected onBoardTouched(): void {
    if (this.interactive() && !this.disabled()) {
      this.boardTouched.emit();
    }
  }

  private handleInput(event: MoveInputEvent): boolean {
    const engine = this.engine;
    const board = this.board;

    if (
      event.type === INPUT_EVENT_TYPE.moveInputCanceled ||
      event.type === INPUT_EVENT_TYPE.moveInputFinished
    ) {
      this.clearSelection();
      return true;
    }

    if (
      !engine ||
      !board ||
      this.destroyed ||
      !this.interactive() ||
      this.disabled() ||
      this.updating() ||
      this.promotionPending ||
      board.isPromotionDialogShown()
    ) {
      return false;
    }

    if (event.type === INPUT_EVENT_TYPE.moveInputStarted) {
      this.clearSelection();

      const square = event.squareFrom ?? event.square;

      if (!square || !/^[a-h][1-8]$/.test(square)) {
        return false;
      }

      const moves = engine.getLegalMoves(square as Square);

      if (moves.length === 0) {
        return false;
      }

      board.addMarker(MARKER_TYPE.framePrimary, square);

      if (this.showLegalMoves()) {
        board.addLegalMovesMarkers(moves);
      }

      return true;
    }

    if (event.type === INPUT_EVENT_TYPE.validateMoveInput) {
      this.clearSelection();

      const from = event.squareFrom as Square;
      const to = event.squareTo as Square;

      if (!from || !to) {
        return false;
      }

      if (engine.requiresPromotion(from, to)) {
        this.requestPromotion(from, to);
        return false;
      }

      const uci = from + to;

      if (engine.isLegalMove(uci)) {
        this.moveRequested.emit(uci);
      }

      return false;
    }

    return true;
  }

  private requestPromotion(
    from: Square,
    to: Square,
  ): void {
    const board = this.board;
    const engine = this.engine;

    if (!board || !engine || this.promotionPending) {
      return;
    }

    const generation = ++this.promotionGeneration;
    const originalFen = engine.fen;
    const color = engine.turn;

    this.promotionPending = true;

    board.showPromotionDialog(to, color, result => {
      this.promotionPending = false;

      if (
        this.destroyed ||
        this.disabled() ||
        !this.interactive() ||
        generation !== this.promotionGeneration ||
        this.fen() !== originalFen
      ) {
        return;
      }

      if (
        result.type !==
        PROMOTION_DIALOG_RESULT_TYPE.pieceSelected
      ) {
        return;
      }

      if (
        result.square !== to ||
        !/^[wb][qrbn]$/.test(result.piece) ||
        result.piece[0] !== color
      ) {
        return;
      }

      const uci = from + to + result.piece[1];

      if (this.engine?.isLegalMove(uci)) {
        this.moveRequested.emit(uci);
      }
    });
  }
}