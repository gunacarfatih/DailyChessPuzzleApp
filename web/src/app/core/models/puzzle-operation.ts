import {
  PuzzleMoveRequest,
  PuzzleHintRequest,
  createOperationId,
} from './puzzle-request';

import {
  DailyPuzzleSession,
} from './puzzle-response';

export type PuzzleOperation =
  | {
      readonly type: 'move';
      readonly request: PuzzleMoveRequest;
    }
  | {
      readonly type: 'hint';
      readonly request: PuzzleHintRequest;
    };

export function createMoveOperation(
  session: DailyPuzzleSession,
  uci: string,
): PuzzleOperation {
  return {
    type: 'move',
    request: {
      sessionId: session.sessionId,
      expectedMoveIndex: session.currentMoveIndex,
      operationId: createOperationId(),
      uci,
    },
  };
}

export function createHintOperation(
  session: DailyPuzzleSession,
): PuzzleOperation {
  return {
    type: 'hint',
    request: {
      sessionId: session.sessionId,
      expectedMoveIndex: session.currentMoveIndex,
      operationId: createOperationId(),
    },
  };
}