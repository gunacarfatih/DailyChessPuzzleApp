import { Chess } from 'chess.js';

export interface WatchMove {
  readonly index: number;
  readonly uci: string;
  readonly san: string;
  readonly fen: string;
}

export interface WatchPositions {
  readonly initialFen: string;
  readonly positions: readonly string[];
  readonly moves: readonly WatchMove[];
  readonly solverSide: 'w' | 'b';
}

export function buildWatchPositions(
  fen: string,
  sequence: string,
): WatchPositions {
  if (!fen.trim()) {
    throw new Error('INVALID_WATCH_FEN');
  }

  const moves = sequence.trim().split(/\s+/).filter(Boolean);

  if (moves.length === 0) {
    throw new Error('EMPTY_WATCH_MOVES');
  }

  const chess = new Chess(fen.trim());
  const initialFen = chess.fen();

  const solverSide = chess.turn() === 'w' ? 'b' : 'w';

  const positions: string[] = [initialFen];
  const preparedMoves: WatchMove[] = [];

  for (const [index, uci] of moves.entries()) {
    if (!/^[a-h][1-8][a-h][1-8][qrbn]?$/.test(uci)) {
      throw new Error(`INVALID_WATCH_MOVE_${index}`);
    }

    const promotion = uci.length === 5
      ? uci[4]
      : undefined;

    const move = chess.move({
      from: uci.slice(0, 2),
      to: uci.slice(2, 4),
      ...(promotion ? { promotion } : {}),
    });

    if (!move) {
      throw new Error(`ILLEGAL_WATCH_MOVE_${index}`);
    }

    const position = chess.fen();

    positions.push(position);

    preparedMoves.push(Object.freeze({
      index: index + 1,
      uci,
      san: move.san,
      fen: position,
    }));
  }

  return Object.freeze({
    initialFen,
    positions: Object.freeze(positions),
    moves: Object.freeze(preparedMoves),
    solverSide,
  });
}