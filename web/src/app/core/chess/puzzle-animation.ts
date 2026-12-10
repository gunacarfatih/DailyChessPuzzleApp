import { ChessEngine } from './chess-engine';

export function buildMoveAnimation(
  initialFen: string,
  moves: readonly string[],
): readonly string[] {
  try {
    const engine = new ChessEngine(initialFen);
    const frames: string[] = [];

    for (const move of moves) {
      if (!engine.play(move)) {
        return [];
      }

      frames.push(engine.fen);
    }

    return frames;
  } catch {
    return [];
  }
}

export function buildRejectedMoveAnimation(
  initialFen: string,
  move: string,
): readonly string[] {
  const frames = buildMoveAnimation(initialFen, [move]);

  return frames.length === 1
    ? [frames[0], initialFen]
    : [];
}