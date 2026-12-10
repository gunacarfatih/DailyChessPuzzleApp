import { TestBed } from '@angular/core/testing';
import { of, Subject, throwError } from 'rxjs';

import { PuzzleSessionStore } from './puzzle-session-store';
import { PuzzleApi } from './puzzle-api';
import { AuthSessionStore } from './auth-session-store';

import { ApiError } from '../models/api-error';

import {
  DailyPuzzleSession,
  PuzzleTodayResponse,
} from '../models/puzzle-response';

import {
  createPuzzleSession,
  createPuzzleToday,
} from '../testing/puzzle-response-fixture';

import {
  createAuthResponse,
} from '../testing/auth-response-fixture';

describe('PuzzleSessionStore', () => {
  let store: PuzzleSessionStore;
  let auth: AuthSessionStore;

  const api = {
    getToday: vi.fn(),
    startSession: vi.fn(),
    submitMove: vi.fn(),
    useHint: vi.fn(),
    getSessionStatus: vi.fn(),
    resetSession: vi.fn(),
  };

  beforeEach(() => {
    vi.resetAllMocks();

    api.getToday.mockReturnValue(of(createPuzzleToday()));
    api.startSession.mockReturnValue(of(createPuzzleSession()));
    api.submitMove.mockReturnValue(of(createPuzzleSession()));
    api.useHint.mockReturnValue(of(createPuzzleSession()));
    api.getSessionStatus.mockReturnValue(of(createPuzzleSession()));
    api.resetSession.mockReturnValue(of(undefined));

    TestBed.configureTestingModule({
      providers: [
        PuzzleSessionStore,
        {
          provide: PuzzleApi,
          useValue: api,
        },
      ],
    });

    store = TestBed.inject(PuzzleSessionStore);
    auth = TestBed.inject(AuthSessionStore);
  });

  it('should start idle', () => {
    expect(store.phase()).toBe('idle');
    expect(store.session()).toBeNull();
    expect(store.canMove()).toBe(false);
  });

  it('should load today and start a session', async () => {
    await store.load();

    expect(api.getToday).toHaveBeenCalledTimes(1);
    expect(api.startSession).toHaveBeenCalledWith(true);
    expect(store.phase()).toBe('ready');
    expect(store.session()?.sessionId).toBe(10);
  });

  it('should preserve the first registered attempt', async () => {
    auth.startSession(
      createAuthResponse(),
      auth.generation(),
    );

    await store.load();

    expect(api.startSession).toHaveBeenCalledWith(false);
  });

  it('should request clean practice for a recorded attempt', async () => {
    auth.startSession(
      createAuthResponse(),
      auth.generation(),
    );

    api.getToday.mockReturnValue(of(createPuzzleToday({
      hasRecordedAttempt: true,
      previousScore: 850,
    })));

    await store.load();

    expect(api.startSession).toHaveBeenCalledWith(true);
  });

  it('should reset an existing guest session before starting', async () => {
    api.getToday.mockReturnValue(of(createPuzzleToday({
      resettableSessionId: 42,
    })));

    await store.load();

    expect(api.resetSession).toHaveBeenCalledExactlyOnceWith(42);
    expect(api.startSession).toHaveBeenCalledExactlyOnceWith(true);
    expect(api.resetSession.mock.invocationCallOrder[0])
      .toBeLessThan(api.startSession.mock.invocationCallOrder[0]);
    expect(store.phase()).toBe('ready');
  });

  it('should reset an existing registered practice session', async () => {
    auth.startSession(
      createAuthResponse(),
      auth.generation(),
    );

    api.getToday.mockReturnValue(of(createPuzzleToday({
      hasRecordedAttempt: true,
      previousScore: 850,
      resettableSessionId: 42,
    })));

    await store.load();

    expect(api.resetSession).toHaveBeenCalledExactlyOnceWith(42);
    expect(api.startSession).toHaveBeenCalledExactlyOnceWith(true);
    expect(store.phase()).toBe('ready');
  });

  it('should never reset the first registered attempt during load', async () => {
    auth.startSession(
      createAuthResponse(),
      auth.generation(),
    );

    api.getToday.mockReturnValue(of(createPuzzleToday({
      hasRecordedAttempt: false,
      resettableSessionId: 42,
    })));

    await store.load();

    expect(api.resetSession).not.toHaveBeenCalled();
    expect(api.startSession).toHaveBeenCalledExactlyOnceWith(false);
  });

  it('should skip reset when no resettable session exists', async () => {
    api.getToday.mockReturnValue(of(createPuzzleToday({
      resettableSessionId: null,
    })));

    await store.load();

    expect(api.resetSession).not.toHaveBeenCalled();
    expect(api.startSession).toHaveBeenCalledExactlyOnceWith(true);
  });

  it('should wait for reset and prevent duplicate loading', async () => {
    const response = new Subject<void>();

    api.getToday.mockReturnValue(of(createPuzzleToday({
      resettableSessionId: 42,
    })));

    api.resetSession.mockReturnValue(response);

    const pending = store.load();

    await Promise.resolve();

    expect(api.resetSession).toHaveBeenCalledTimes(1);
    expect(api.startSession).not.toHaveBeenCalled();
    expect(store.busy()).toBe(true);

    await store.load();

    expect(api.getToday).toHaveBeenCalledTimes(1);
    expect(api.resetSession).toHaveBeenCalledTimes(1);

    response.next(undefined);
    response.complete();

    await pending;

    expect(api.startSession).toHaveBeenCalledTimes(1);
    expect(store.phase()).toBe('ready');
  });

  it('should not start a session when reset fails', async () => {
    api.getToday.mockReturnValue(of(createPuzzleToday({
      resettableSessionId: 42,
    })));

    api.resetSession.mockReturnValue(
      throwError(() => new ApiError(
        'api',
        409,
        'SESSION_VERSION_CONFLICT',
      )),
    );

    await store.load();

    expect(api.startSession).not.toHaveBeenCalled();
    expect(api.resetSession).toHaveBeenCalledTimes(1);
    expect(store.phase()).toBe('error');
    expect(store.session()).toBeNull();
  });

  it('should not start a session after auth changes during reset', async () => {
    const response = new Subject<void>();

    api.getToday.mockReturnValue(of(createPuzzleToday({
      resettableSessionId: 42,
    })));

    api.resetSession.mockReturnValue(response);

    const pending = store.load();

    await Promise.resolve();

    expect(api.resetSession).toHaveBeenCalledTimes(1);

    auth.startSession(
      createAuthResponse(),
      auth.generation(),
    );

    response.next(undefined);
    response.complete();

    await pending;

    expect(api.startSession).not.toHaveBeenCalled();
    expect(store.session()).toBeNull();
    expect(store.phase()).toBe('idle');
  });

  it('should retry loading with fresh session metadata after conflict', async () => {
    api.getToday.mockReturnValueOnce(of(createPuzzleToday()));

    api.startSession.mockReturnValueOnce(
      throwError(() => new ApiError(
        'api',
        409,
        'SESSION_VERSION_CONFLICT',
      )),
    );

    await store.load();

    expect(store.phase()).toBe('error');
    expect(api.startSession).toHaveBeenCalledTimes(1);

    api.getToday.mockReturnValueOnce(of(createPuzzleToday({
      resettableSessionId: 42,
    })));

    await store.load();

    expect(api.getToday).toHaveBeenCalledTimes(2);
    expect(api.resetSession).toHaveBeenCalledExactlyOnceWith(42);
    expect(api.startSession).toHaveBeenCalledTimes(2);
    expect(store.phase()).toBe('ready');
  });

  it('should expose the restored FEN', async () => {
    await store.load();

    expect(store.currentFen()).not.toBeNull();
    expect(store.lastMove()).toBe('e2e4');
  });

  it('should determine the player color', async () => {
    await store.load();

    expect(store.playerColor()).toBe('b');
    expect(store.isFlipped()).toBe(true);
  });

  it('should expose the server score', async () => {
    await store.load();

    expect(store.remainingScore()).toBe(1000);
    expect(store.finalScore()).toBeNull();
  });

  it('should reject a mismatched puzzle ID', async () => {
    api.startSession.mockReturnValue(of(createPuzzleSession({
      puzzleId: 999,
    })));

    await store.load();

    expect(store.phase()).toBe('error');
    expect(store.session()).toBeNull();
  });

  it('should prevent duplicate loading', async () => {
    const response = new Subject<PuzzleTodayResponse>();

    api.getToday.mockReturnValue(response);

    const first = store.load();
    await store.load();

    expect(api.getToday).toHaveBeenCalledTimes(1);

    response.next(createPuzzleToday());

    await first;
  });

  it('should reject moves before loading', async () => {
    await store.submitMove('e7e5');

    expect(api.submitMove).not.toHaveBeenCalled();
  });

  it('should reject illegal local moves', async () => {
    await store.load();
    await store.submitMove('e7e4');

    expect(api.submitMove).not.toHaveBeenCalled();
  });

  it('should submit a legal move', async () => {
    await store.load();

    api.submitMove.mockReturnValue(of(createPuzzleSession({
      playedMoves: ['e2e4', 'e7e5', 'g1f3'],
      currentMoveIndex: 3,
    })));

    await store.submitMove('e7e5');

    expect(api.submitMove).toHaveBeenCalledWith({
      sessionId: 10,
      expectedMoveIndex: 1,
      operationId: expect.any(String),
      uci: 'e7e5',
    });

    expect(store.feedback()).toBe('correct');
    expect(store.lastMove()).toBe('g1f3');
    expect(store.phase()).toBe('ready');
  });

  it('should preserve the board after a wrong move', async () => {
    await store.load();

    const previousFen = store.currentFen();

    api.submitMove.mockReturnValue(of(createPuzzleSession({
      wrongMoves: 1,
      remainingScore: 850,
    })));

    await store.submitMove('e7e5');

    expect(store.feedback()).toBe('wrong');
    expect(store.wrongMoves()).toBe(1);
    expect(store.currentFen()).toBe(previousFen);
    expect(store.remainingScore()).toBe(850);
  });

  it('should prevent concurrent move and hint requests', async () => {
    await store.load();

    const response = new Subject<DailyPuzzleSession>();

    api.submitMove.mockReturnValue(response);

    const first = store.submitMove('e7e5');

    await store.submitMove('d7d5');
    await store.useHint();

    expect(api.submitMove).toHaveBeenCalledTimes(1);
    expect(api.useHint).not.toHaveBeenCalled();
    expect(store.busy()).toBe(true);

    response.next(createPuzzleSession({
      wrongMoves: 1,
    }));

    await first;

    expect(store.busy()).toBe(false);
  });

  it('should request a hint', async () => {
    await store.load();

    api.useHint.mockReturnValue(of(createPuzzleSession({
      usedHint: true,
      hintCount: 1,
      canUseHint: false,
      hintFromSquare: 'e7',
      hintToSquare: 'e5',
      hintSquare: 'e7',
    })));

    await store.useHint();

    expect(store.hintMove()).toBe('e7e5');
    expect(store.hintCount()).toBe(1);
    expect(store.usedHint()).toBe(true);
    expect(store.feedback()).toBe('hint');
    expect(store.canUseHint()).toBe(false);
  });

  it('should hide a hint without changing server state', async () => {
    api.startSession.mockReturnValue(of(createPuzzleSession({
      usedHint: true,
      hintCount: 1,
      hintFromSquare: 'e7',
      hintToSquare: 'e5',
    })));

    await store.load();

    store.clearHint();

    expect(store.hintMove()).toBeNull();
    expect(store.usedHint()).toBe(true);
    expect(store.hintCount()).toBe(1);
  });

  it('should reject hints when unavailable', async () => {
    api.startSession.mockReturnValue(of(createPuzzleSession({
      canUseHint: false,
    })));

    await store.load();
    await store.useHint();

    expect(api.useHint).not.toHaveBeenCalled();
  });

  it('should complete a solved puzzle', async () => {
    await store.load();

    api.submitMove.mockReturnValue(of(createPuzzleSession({
      playedMoves: ['e2e4', 'e7e5'],
      currentMoveIndex: 2,
      isSolved: true,
      isCompleted: true,
      canUseHint: false,
      score: 920,
    })));

    await store.submitMove('e7e5');

    expect(store.phase()).toBe('solved');
    expect(store.feedback()).toBe('solved');
    expect(store.finalScore()).toBe(920);
    expect(store.canMove()).toBe(false);
  });

  it('should complete a depleted puzzle', async () => {
    await store.load();

    api.submitMove.mockReturnValue(of(createPuzzleSession({
      wrongMoves: 5,
      isScoreDepleted: true,
      isCompleted: true,
      remainingScore: 0,
      score: 0,
    })));

    await store.submitMove('e7e5');

    expect(store.phase()).toBe('depleted');
    expect(store.feedback()).toBe('depleted');
    expect(store.finalScore()).toBe(0);
    expect(store.canMove()).toBe(false);
  });

  it('should retain an operation after a timeout', async () => {
    await store.load();

    api.submitMove.mockReturnValue(
      throwError(() => new ApiError('timeout')),
    );

    await store.submitMove('e7e5');

    expect(store.phase()).toBe('error');
    expect(store.canRetry()).toBe(true);
    expect(store.state().pendingOperation).not.toBeNull();
    expect(store.canMove()).toBe(false);
  });

  it('should retry using exactly the same request', async () => {
    await store.load();

    api.submitMove.mockReturnValueOnce(
      throwError(() => new ApiError('timeout')),
    );

    await store.submitMove('e7e5');

    const original = api.submitMove.mock.calls[0][0];

    api.submitMove.mockReturnValueOnce(of(createPuzzleSession({
      playedMoves: ['e2e4', 'e7e5', 'g1f3'],
      currentMoveIndex: 3,
    })));

    await store.retryPending();

    expect(api.submitMove.mock.calls[1][0]).toEqual(original);
    expect(store.phase()).toBe('ready');
    expect(store.state().pendingOperation).toBeNull();
  });

  it('should preserve a hint operation ID on retry', async () => {
    await store.load();

    api.useHint.mockReturnValueOnce(
      throwError(() => new ApiError('api', 429)),
    );

    await store.useHint();

    const original = api.useHint.mock.calls[0][0];

    api.useHint.mockReturnValueOnce(of(createPuzzleSession({
      usedHint: true,
      hintCount: 1,
    })));

    await store.retryPending();

    expect(api.useHint.mock.calls[1][0]).toEqual(original);
    expect(store.state().pendingOperation).toBeNull();
  });

  it('should prevent new operations during uncertain results', async () => {
    await store.load();

    api.submitMove.mockReturnValue(
      throwError(() => new ApiError('timeout')),
    );

    await store.submitMove('e7e5');
    await store.submitMove('d7d5');
    await store.useHint();
    await store.reset();
    await store.load();
    await store.recoverSession();

    expect(api.submitMove).toHaveBeenCalledTimes(1);
    expect(api.useHint).not.toHaveBeenCalled();
    expect(api.resetSession).not.toHaveBeenCalled();
    expect(api.getToday).toHaveBeenCalledTimes(1);
    expect(api.getSessionStatus).not.toHaveBeenCalled();
  });

  it('should allow recovery after a version conflict', async () => {
    await store.load();

    api.submitMove.mockReturnValue(
      throwError(() => new ApiError(
        'api',
        409,
        'SESSION_VERSION_CONFLICT',
      )),
    );

    await store.submitMove('e7e5');

    expect(store.canRetry()).toBe(false);
    expect(store.state().pendingOperation).toBeNull();

    await store.recoverSession();

    expect(api.getSessionStatus).toHaveBeenCalledWith(10);
    expect(store.phase()).toBe('ready');
  });

  it('should reject a regressing server response', async () => {
    await store.load();

    api.submitMove.mockReturnValue(of(createPuzzleSession({
      playedMoves: [],
      currentMoveIndex: 0,
    })));

    await store.submitMove('e7e5');

    expect(store.phase()).toBe('error');
    expect(store.session()?.currentMoveIndex).toBe(1);
    expect(store.canRetry()).toBe(true);
  });

  it('should reset a guest session', async () => {
    await store.load();
    await store.reset();

    expect(api.resetSession).toHaveBeenCalledWith(10);
    expect(api.getToday).toHaveBeenCalledTimes(2);
    expect(store.phase()).toBe('ready');
  });

  it('should not reset an unfinished first registered attempt', async () => {
    auth.startSession(
      createAuthResponse(),
      auth.generation(),
    );

    await store.load();
    await store.reset();

    expect(api.resetSession).not.toHaveBeenCalled();
  });

  it('should ignore a response after clear', async () => {
    await store.load();

    const response = new Subject<DailyPuzzleSession>();

    api.submitMove.mockReturnValue(response);

    const pending = store.submitMove('e7e5');

    store.clear();

    response.next(createPuzzleSession({
      wrongMoves: 1,
    }));

    await pending;

    expect(store.phase()).toBe('idle');
    expect(store.session()).toBeNull();
  });

  it('should hide old state after an auth change', async () => {
    await store.load();

    auth.startSession(
      createAuthResponse(),
      auth.generation(),
    );

    expect(store.session()).toBeNull();
    expect(store.phase()).toBe('idle');
    expect(store.canMove()).toBe(false);
  });

  it('should ignore an in-flight response after auth changes', async () => {
    await store.load();

    const response = new Subject<DailyPuzzleSession>();

    api.submitMove.mockReturnValue(response);

    const pending = store.submitMove('e7e5');

    auth.startSession(
      createAuthResponse(),
      auth.generation(),
    );

    response.next(createPuzzleSession({
      wrongMoves: 1,
    }));

    await pending;

    expect(store.session()).toBeNull();
    expect(store.phase()).toBe('idle');
  });

  it('should clear feedback independently of game state', async () => {
    await store.load();

    api.submitMove.mockReturnValue(of(createPuzzleSession({
      wrongMoves: 1,
    })));

    await store.submitMove('e7e5');

    store.clearFeedback();

    expect(store.feedback()).toBe('none');
    expect(store.wrongMoves()).toBe(1);
  });
});