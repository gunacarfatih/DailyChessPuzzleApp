import {
  createOperationId,
  isOperationId,
} from './puzzle-request';

import {
  TEST_OPERATION_ID,
} from '../testing/puzzle-response-fixture';

describe('Puzzle operation requests', () => {
  it('should accept a valid operation ID', () => {
    expect(isOperationId(TEST_OPERATION_ID)).toBe(true);
  });

  it.each([
    null,
    '',
    'invalid',
    '00000000-0000-0000-0000-000000000000',
    `${TEST_OPERATION_ID}\n`,
    TEST_OPERATION_ID.slice(1),
  ])('should reject invalid operation ID %s', value => {
    expect(isOperationId(value)).toBe(false);
  });

  it('should generate valid unique operation IDs', () => {
    const first = createOperationId();
    const second = createOperationId();

    expect(isOperationId(first)).toBe(true);
    expect(isOperationId(second)).toBe(true);
    expect(first).not.toBe(second);
  });
});