import {
  Chess,
  DEFAULT_POSITION,
  validateFen,
  type Color,
  type Square,
  type Move,
} from 'chess.js';

export type PromotionPiece = 'q' | 'r' | 'b' | 'n';

export interface ChessMove {
  readonly from: Square;
  readonly to: Square;
  readonly promotion?: PromotionPiece;
  readonly uci: string;
  readonly san: string;
}

export interface ChessPositionStatus {
  readonly turn: Color;
  readonly isCheck: boolean;
  readonly isCheckmate: boolean;
  readonly isStalemate: boolean;
  readonly isDraw: boolean;
  readonly isGameOver: boolean;
}

export class ChessEngine {
  private game: Chess;

  constructor(fen: string = DEFAULT_POSITION) {
    this.game = new Chess(fen);
  }

  static isValidFen(fen: string): boolean {
    return validateFen(fen).ok;
  }

  get fen(): string {
    return this.game.fen();
  }

  get turn(): Color {
    return this.game.turn();
  }

  get status(): ChessPositionStatus {
    return {
      turn: this.game.turn(),
      isCheck: this.game.isCheck(),
      isCheckmate: this.game.isCheckmate(),
      isStalemate: this.game.isStalemate(),
      isDraw: this.game.isDraw(),
      isGameOver: this.game.isGameOver(),
    };
  }

  load(fen: string): boolean {
    if (!ChessEngine.isValidFen(fen)) {
      return false;
    }

    try {
      const nextGame = new Chess(fen);
      this.game = nextGame;
      return true;
    } catch {
      return false;
    }
  }

  reset(): void {
    this.game.reset();
  }

  getLegalMoves(square?: Square): readonly ChessMove[] {
    const moves = square
      ? this.game.moves({ square, verbose: true })
      : this.game.moves({ verbose: true });

    return moves.map(move => this.mapMove(move));
  }

  getLegalDestinations(square: Square): readonly Square[] {
    return [
      ...new Set(
        this.getLegalMoves(square).map(move => move.to)
      ),
    ];
  }

  isLegalMove(uci: string): boolean {
    if (!this.isValidUci(uci)) {
      return false;
    }

    return this.getLegalMoves(
      uci.slice(0, 2) as Square
    ).some(move => move.uci === uci);
  }

  requiresPromotion(from: Square, to: Square): boolean {
    return this.getLegalMoves(from).some(
      move => move.to === to && move.promotion !== undefined
    );
  }

  play(uci: string): ChessMove | null {
    if (!this.isLegalMove(uci)) {
      return null;
    }

    try {
      const move = this.game.move({
        from: uci.slice(0, 2),
        to: uci.slice(2, 4),
        ...(uci.length === 5
          ? { promotion: uci[4] }
          : {}),
      });

      return this.mapMove(move);
    } catch {
      return null;
    }
  }

  preview(uci: string): string | null {
    if (!this.isLegalMove(uci)) {
      return null;
    }

    const copy = new ChessEngine(this.fen);

    return copy.play(uci) ? copy.fen : null;
  }

  undo(): ChessMove | null {
    const move = this.game.undo();

    return move ? this.mapMove(move) : null;
  }

  getHistory(): readonly ChessMove[] {
    return this.game
      .history({ verbose: true })
      .map(move => this.mapMove(move));
  }

  private isValidUci(uci: string): boolean {
    return (
      (uci.length === 4 || uci.length === 5) &&
      /^[a-h][1-8][a-h][1-8][qrbn]?$/.test(uci)
    );
  }

  private mapMove(move: Move): ChessMove {
    return {
      from: move.from,
      to: move.to,
      ...(move.promotion
        ? { promotion: move.promotion as PromotionPiece }
        : {}),
      uci: `${move.from}${move.to}${move.promotion ?? ''}`,
      san: move.san,
    };
  }
}