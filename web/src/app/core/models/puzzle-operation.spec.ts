import {
  createMoveOperation,
  createHintOperation,
} from './puzzle-operation';

import { isOperationId } from './puzzle-request';

import {
  createPuzzleSession,
} from '../testing/puzzle-response-fixture';

describe('PuzzleOperation', () => {
  const session = createPuzzleSession();

  it('should create a move operation', () => {
    const operation = createMoveOperation(session, 'e7e5');

    expect(operation.type).toBe('move');

    expect(operation.request).toEqual({
      sessionId: 10,
      expectedMoveIndex: 1,
      operationId: expect.any(String),
      uci: 'e7e5',
    });
  });

  it('should create a hint operation', () => {
    const operation = createHintOperation(session);

    expect(operation.type).toBe('hint');

    expect(operation.request).toEqual({
      sessionId: 10,
      expectedMoveIndex: 1,
      operationId: expect.any(String),
    });
  });

  it('should generate valid operation IDs', () => {
    expect(
      isOperationId(
        createMoveOperation(session, 'e7e5').request.operationId,
      ),
    ).toBe(true);

    expect(
      isOperationId(
        createHintOperation(session).request.operationId,
      ),
    ).toBe(true);
  });

  it('should generate different IDs for separate operations', () => {
    const first = createHintOperation(session);
    const second = createHintOperation(session);

    expect(first.request.operationId)
      .not.toBe(second.request.operationId);
  });

  it('should preserve the expected move index', () => {
    const operation = createHintOperation(
      createPuzzleSession({ currentMoveIndex: 5 }),
    );

    expect(operation.request.expectedMoveIndex).toBe(5);
  });
});