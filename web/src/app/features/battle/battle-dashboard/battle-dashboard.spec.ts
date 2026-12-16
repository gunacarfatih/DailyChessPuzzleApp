import { signal } from '@angular/core';
import { BattleDashboard, localBattleResult } from './battle-dashboard';

describe('Battle board feedback', () => {
  it('only displays the local acknowledgement for the matching puzzle and action', () => {
    const snapshot = {
      matchId: 'a', player: { actionVersion: 3 }, puzzle: { position: 2 },
      isCorrect: true, puzzleSolved: true,
    };
    expect(localBattleResult(null, snapshot)).toBeNull();
    expect(localBattleResult(snapshot, snapshot)).toBe('correct');
    expect(localBattleResult({ ...snapshot, puzzleSolved: false }, snapshot)).toBeNull();
    expect(localBattleResult({ ...snapshot, puzzleSolved: false, isCorrect: false }, snapshot)).toBe('wrong');
    expect(localBattleResult(snapshot, { ...snapshot, matchId: 'b' })).toBeNull();
    expect(localBattleResult(snapshot, { ...snapshot, puzzle: { position: 3 } })).toBeNull();
    expect(localBattleResult(snapshot, { ...snapshot, player: { actionVersion: 4 } })).toBeNull();
  });
});

describe('BattleDashboard configuration', () => {
  function create() {
    return {
      locked: signal(false),
      hasMatch: signal(false),
      store: {
        queued: signal(false),
      },
      duration: signal(180),
    };
  }

  it('allows duration changes before matchmaking', () => {
    const context = create();

    BattleDashboard.prototype.selectDuration.call(
      context as unknown as BattleDashboard, 300,
    );

    expect(context.duration()).toBe(300);
  });

  it('locks duration during operations', () => {
    const context = create();
    context.locked.set(true);

    BattleDashboard.prototype.selectDuration.call(
      context as unknown as BattleDashboard, 300,
    );

    expect(context.duration()).toBe(180);
  });

  it('locks duration while queued', () => {
    const context = create();
    context.store.queued.set(true);

    BattleDashboard.prototype.selectDuration.call(
      context as unknown as BattleDashboard, 300,
    );

    expect(context.duration()).toBe(180);
  });

  it('locks duration when a match exists', () => {
    const context = create();
    context.hasMatch.set(true);

    BattleDashboard.prototype.selectDuration.call(
      context as unknown as BattleDashboard, 300,
    );

    expect(context.duration()).toBe(180);
  });
});
