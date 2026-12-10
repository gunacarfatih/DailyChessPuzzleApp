import { ApiError } from './api-error';

import {
  puzzleErrorMessage,
  canRetryPuzzleOperation,
} from './puzzle-error-message';

describe('Puzzle errors', () => {
  it('should return an empty message without an error', () => {
    expect(puzzleErrorMessage(null)).toBe('');
  });

  it('should localize session conflicts', () => {
    expect(
      puzzleErrorMessage(
        new ApiError('api', 409, 'SESSION_VERSION_CONFLICT'),
      ),
    ).toContain('eşitlenmeli');
  });

  it('should localize rate limits', () => {
    expect(
      puzzleErrorMessage(
        new ApiError('api', 429, 'RATE_LIMIT_EXCEEDED'),
      ),
    ).toContain('bekleyin');
  });

  it('should localize connection errors', () => {
    expect(
      puzzleErrorMessage(
        new ApiError('connection'),
      ),
    ).toContain('bağlanılamadı');
  });

  it.each([408, 429, 500, 502, 503, 504])(
    'should allow retry for HTTP %s',
    status => {
      expect(
        canRetryPuzzleOperation(new ApiError('api', status)),
      ).toBe(true);
    },
  );

  it.each([400, 401, 403, 404, 409, 422])(
    'should not retry HTTP %s automatically',
    status => {
      expect(
        canRetryPuzzleOperation(new ApiError('api', status)),
      ).toBe(false);
    },
  );

  it('should preserve an operation after a timeout', () => {
    expect(
      canRetryPuzzleOperation(new ApiError('timeout')),
    ).toBe(true);
  });

  it('should preserve an operation after a connection failure', () => {
    expect(
      canRetryPuzzleOperation(new ApiError('connection')),
    ).toBe(true);
  });

  it('should preserve an operation after an invalid response', () => {
    expect(
      canRetryPuzzleOperation(new ApiError('invalidResponse')),
    ).toBe(true);
  });
});