import { createOperationId } from './puzzle-request';

export interface BonusOperationRequest {
  readonly expectedMoveIndex: number;
  readonly operationId: string;
}

export interface BonusMoveRequest
  extends BonusOperationRequest {
  readonly uci: string;
}

export type BonusHintRequest = BonusOperationRequest;

export type BonusOperation =
  | {
      readonly type: 'move';
      readonly request: BonusMoveRequest;
    }
  | {
      readonly type: 'hint';
      readonly request: BonusHintRequest;
    };

export function createBonusMoveOperation(
  expectedMoveIndex: number,
  uci: string,
): BonusOperation {
  return {
    type: 'move',
    request: {
      expectedMoveIndex,
      operationId: createOperationId(),
      uci,
    },
  };
}

export function createBonusHintOperation(
  expectedMoveIndex: number,
): BonusOperation {
  return {
    type: 'hint',
    request: {
      expectedMoveIndex,
      operationId: createOperationId(),
    },
  };
}