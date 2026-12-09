import {
  createBonusMoveOperation,
  createBonusHintOperation,
} from './bonus-request';

import { isOperationId } from './puzzle-request';

describe('Bonus request models', () => {
  it('creates a move operation', () => {
    const operation = createBonusMoveOperation(1, 'e7e5');

    expect(operation.type).toBe('move');
    expect(operation.request.expectedMoveIndex).toBe(1);
  });

  it('creates a valid move operation ID', () => {
    expect(isOperationId(
      createBonusMoveOperation(1, 'e7e5').request.operationId,
    )).toBe(true);
  });

  it('creates a hint operation', () => {
    const operation = createBonusHintOperation(3);

    expect(operation.type).toBe('hint');
    expect(operation.request.expectedMoveIndex).toBe(3);
  });

  it('creates a valid hint operation ID', () => {
    expect(isOperationId(
      createBonusHintOperation(1).request.operationId,
    )).toBe(true);
  });

  it('creates unique operation IDs', () => {
    expect(
      createBonusHintOperation(1).request.operationId,
    ).not.toBe(
      createBonusHintOperation(1).request.operationId,
    );
  });
});