import {
  DailyPuzzleSession,
  PuzzleTodayResponse,
} from './puzzle-response';

import { PuzzleOperation } from './puzzle-operation';
import { ApiError } from './api-error';

export type PuzzlePhase =
  | 'idle'
  | 'loading'
  | 'ready'
  | 'submitting'
  | 'requestingHint'
  | 'resetting'
  | 'recovering'
  | 'solved'
  | 'depleted'
  | 'completed'
  | 'error';

export type PuzzleFeedback =
  | 'none'
  | 'correct'
  | 'wrong'
  | 'hint'
  | 'solved'
  | 'depleted';

export interface PuzzleState {
  readonly phase: PuzzlePhase;
  readonly today: PuzzleTodayResponse | null;
  readonly session: DailyPuzzleSession | null;
  readonly pendingOperation: PuzzleOperation | null;
  readonly feedback: PuzzleFeedback;
  readonly error: ApiError | null;
  readonly hintVisible: boolean;
}

export function createInitialPuzzleState(): PuzzleState {
  return {
    phase: 'idle',
    today: null,
    session: null,
    pendingOperation: null,
    feedback: 'none',
    error: null,
    hintVisible: false,
  };
}

export function resolvePuzzlePhase(
  session: DailyPuzzleSession,
): PuzzlePhase {
  if (session.isScoreDepleted) {
    return 'depleted';
  }

  if (session.isSolved) {
    return 'solved';
  }

  if (session.isCompleted) {
    return 'completed';
  }

  return 'ready';
}