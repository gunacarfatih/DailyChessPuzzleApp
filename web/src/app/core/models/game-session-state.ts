import type { ApiError } from './api-error';

export type GameSessionPhase =
  | 'idle'
  | 'starting'
  | 'recovering'
  | 'ready'
  | 'submitting'
  | 'error';

export interface VersionedGameSession {
  readonly sessionId: string;
  readonly version: number;
}

export interface VersionedGameOperation {
  readonly operationId: string;
  readonly version: number;
  readonly puzzleId: number;
}

export interface PendingGameOperation<T> {
  readonly sessionId: string;
  readonly request: T;
}

export interface GameSessionState<TSession, TOperation> {
  readonly session: TSession | null;
  readonly phase: GameSessionPhase;
  readonly pending: PendingGameOperation<TOperation> | null;
  readonly error: ApiError | null;
}

export function createGameSessionState<TSession, TOperation>():
  GameSessionState<TSession, TOperation> {
  return {
    session: null,
    phase: 'idle',
    pending: null,
    error: null,
  };
}
