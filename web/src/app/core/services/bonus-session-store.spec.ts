import { TestBed } from '@angular/core/testing';
import { of, Subject, throwError } from 'rxjs';

import { BonusSessionStore } from './bonus-session-store';
import { BonusApi } from './bonus-api';
import { AuthSessionStore } from './auth-session-store';

import { ApiError } from '../models/api-error';
import { BonusOperationResponse } from '../models/bonus-response';

import { createAuthResponse } from '../testing/auth-response-fixture';

import {
  createBonusStatus,
  createLockedBonus,
  createActiveBonus,
  createBonusOperation,
  createBonusResult,
} from '../testing/bonus-response-fixture';

describe('BonusSessionStore', () => {
  let store: BonusSessionStore;
  let auth: AuthSessionStore;

  const api = {
    getStatus: vi.fn(),
    start: vi.fn(),
    submitMove: vi.fn(),
    useHint: vi.fn(),
    submit: vi.fn(),
  };

  beforeEach(() => {
    vi.resetAllMocks();

    api.getStatus.mockReturnValue(of(createBonusStatus()));
    api.start.mockReturnValue(of(createActiveBonus()));
    api.submitMove.mockReturnValue(of(createBonusOperation()));
    api.useHint.mockReturnValue(of(createBonusOperation()));
    api.submit.mockReturnValue(of(createBonusResult()));

    TestBed.configureTestingModule({
      providers: [
        BonusSessionStore,
        { provide: BonusApi, useValue: api },
      ],
    });

    auth = TestBed.inject(AuthSessionStore);

    auth.startSession(
      createAuthResponse(),
      auth.generation(),
    );

    store = TestBed.inject(BonusSessionStore);
  });

  async function startGame(): Promise<void> {
    await store.load();
    await store.start();
  }

  it('starts idle', () => {
    expect(store.phase()).toBe('idle');
    expect(store.canMove()).toBe(false);
  });

  it('blocks guest users', async () => {
    auth.clearSession();

    await store.load();

    expect(store.phase()).toBe('guest');
    expect(api.getStatus).not.toHaveBeenCalled();
  });

  it('loads a locked bonus', async () => {
    api.getStatus.mockReturnValue(of(createLockedBonus()));

    await store.load();

    expect(store.phase()).toBe('locked');
    expect(store.canStart()).toBe(false);
  });

  it('loads an available bonus', async () => {
    await store.load();

    expect(store.phase()).toBe('available');
    expect(store.canStart()).toBe(true);
    expect(store.canMove()).toBe(false);
  });

  it('does not start a locked bonus', async () => {
    api.getStatus.mockReturnValue(of(createLockedBonus()));

    await store.load();
    await store.start();

    expect(api.start).not.toHaveBeenCalled();
  });

  it('starts an available bonus', async () => {
    await startGame();

    expect(store.phase()).toBe('ready');
    expect(store.canMove()).toBe(true);
    expect(store.remainingSeconds()).toBe(300);
  });

  it('restores an existing session', async () => {
    api.getStatus.mockReturnValue(of(
      createActiveBonus({ remainingSeconds: 120 }),
    ));

    await store.load();

    expect(store.phase()).toBe('ready');
    expect(store.remainingTime()).toBe('02:00');
    expect(api.start).not.toHaveBeenCalled();
  });

  it('restores the board position', async () => {
    await startGame();

    expect(store.currentFen()).not.toBeNull();
    expect(store.lastMove()).toBe('e2e4');
  });

  it('determines the player color', async () => {
    await startGame();

    expect(store.playerColor()).toBe('b');
    expect(store.isFlipped()).toBe(true);
  });

  it('rejects an illegal move locally', async () => {
    await startGame();
    await store.submitMove('e7e4');

    expect(api.submitMove).not.toHaveBeenCalled();
  });

  it('processes a correct move', async () => {
    await startGame();

    api.submitMove.mockReturnValue(of(createBonusOperation({
      playedMoves: ['e2e4', 'e7e5', 'g1f3'],
      currentMoveIndex: 3,
    })));

    await store.submitMove('e7e5');

    expect(store.feedback()).toBe('correct');
    expect(store.lastMove()).toBe('g1f3');
  });

  it('processes a wrong move', async () => {
    await startGame();

    api.submitMove.mockReturnValue(of(
      createBonusOperation({ wrongMoves: 1 }),
    ));

    await store.submitMove('e7e5');

    expect(store.feedback()).toBe('wrong');
    expect(store.wrongMoves()).toBe(1);
  });

  it('shows a hint', async () => {
    await startGame();

    api.useHint.mockReturnValue(of(createBonusOperation({
      usedHint: true,
      hintCount: 1,
      canUseHint: false,
      hintFromSquare: 'e7',
      hintToSquare: 'e5',
    })));

    await store.useHint();

    expect(store.hintMove()).toBe('e7e5');
    expect(store.hintCount()).toBe(1);
    expect(store.canUseHint()).toBe(false);
  });

  it('clears the hint overlay', async () => {
    await startGame();

    api.useHint.mockReturnValue(of(createBonusOperation({
      hintFromSquare: 'e7',
      hintToSquare: 'e5',
    })));

    await store.useHint();
    store.clearHint();

    expect(store.hintMove()).toBeNull();
  });

  it('blocks simultaneous operations', async () => {
    await startGame();

    const response = new Subject<BonusOperationResponse>();

    api.submitMove.mockReturnValue(response);

    const pending = store.submitMove('e7e5');

    await store.useHint();

    expect(api.useHint).not.toHaveBeenCalled();

    response.next(createBonusOperation());

    await pending;
  });

  it('reuses the operation ID after a timeout', async () => {
    await startGame();

    api.submitMove.mockReturnValue(
      throwError(() => new ApiError('timeout')),
    );

    await store.submitMove('e7e5');

    const original = api.submitMove.mock.calls[0][0];

    expect(store.canRetry()).toBe(true);

    api.submitMove.mockReturnValue(of(createBonusOperation()));

    await store.retryPending();

    expect(api.submitMove.mock.calls[1][0]).toEqual(original);
  });

  it('rejects a regressing move index', async () => {
    await startGame();

    api.submitMove.mockReturnValue(of(createBonusOperation({
      playedMoves: [],
      currentMoveIndex: 0,
    })));

    await store.submitMove('e7e5');

    expect(store.phase()).toBe('error');
    expect(store.puzzle()?.currentMoveIndex).toBe(1);
  });

  it('rejects a mismatched puzzle ID', async () => {
    await startGame();

    api.submitMove.mockReturnValue(of(createBonusOperation({
      puzzleId: 999,
    })));

    await store.submitMove('e7e5');

    expect(store.phase()).toBe('error');
  });

  it('automatically saves a solved bonus', async () => {
    await startGame();

    api.submitMove.mockReturnValue(of(createBonusOperation({
      playedMoves: ['e2e4', 'e7e5'],
      currentMoveIndex: 2,
      isSolved: true,
      isCompleted: true,
      canUseHint: false,
    })));

    await store.submitMove('e7e5');

    expect(api.submit).toHaveBeenCalledTimes(1);
    expect(store.phase()).toBe('completed');
    expect(store.finalScore()).toBe(900);
  });

  it('saves a score-depleted bonus', async () => {
    await startGame();

    api.submitMove.mockReturnValue(of(createBonusOperation({
      isScoreDepleted: true,
      isCompleted: true,
      isSolved: false,
      remainingScore: 0,
      score: 0,
    })));

    api.submit.mockReturnValue(of(createBonusResult({
      score: 0,
      isScoreDepleted: true,
    })));

    await store.submitMove('e7e5');

    expect(store.phase()).toBe('depleted');
    expect(store.finalScore()).toBe(0);
  });

  it('loads a completed bonus without starting again', async () => {
    api.getStatus.mockReturnValue(of(createActiveBonus({
      isCompleted: true,
      remainingSeconds: 0,
      score: 850,
    })));

    await store.load();

    expect(store.phase()).toBe('completed');
    expect(store.finalScore()).toBe(850);
    expect(store.canMove()).toBe(false);
    expect(api.start).not.toHaveBeenCalled();
  });

  it('loads an expired completed bonus', async () => {
    api.getStatus.mockReturnValue(of(createActiveBonus({
      isExpired: true,
      isCompleted: true,
      remainingSeconds: 0,
      score: 0,
    })));

    await store.load();

    expect(store.phase()).toBe('expired');
    expect(store.canMove()).toBe(false);
  });

  it('clears the current state', async () => {
    await startGame();

    store.clear();

    expect(store.phase()).toBe('idle');
    expect(store.puzzle()).toBeNull();
  });

  it('hides the previous account state after logout', async () => {
    await startGame();

    auth.clearSession();

    expect(store.puzzle()).toBeNull();
    expect(store.canMove()).toBe(false);
  });

  it('ignores an in-flight move after logout', async () => {
    await startGame();

    const response = new Subject<BonusOperationResponse>();

    api.submitMove.mockReturnValue(response);

    const pending = store.submitMove('e7e5');

    auth.clearSession();

    response.next(createBonusOperation());

    await pending;

    expect(store.puzzle()).toBeNull();
  });
});