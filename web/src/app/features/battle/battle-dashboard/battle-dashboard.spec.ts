import { signal } from '@angular/core';
import { BattleDashboard } from './battle-dashboard';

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
