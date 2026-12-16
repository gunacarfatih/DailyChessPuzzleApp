import { signal } from '@angular/core';
import { RushDashboard } from './rush-dashboard';

describe('RushDashboard configuration', () => {
  function create() {
    return {
      active: signal(false),
      working: signal(false),
      store: {
        busy: signal(false),
        pending: signal<unknown>(null),
      },
      selectedDuration: signal(180),
      period: signal('daily'),
    };
  }

  it('allows duration changes while idle', () => {
    const context = create();

    RushDashboard.prototype.selectDuration.call(
      context as unknown as RushDashboard, 300,
    );

    expect(context.selectedDuration()).toBe(300);
  });

  it('locks duration during active games', () => {
    const context = create();
    context.active.set(true);

    RushDashboard.prototype.selectDuration.call(
      context as unknown as RushDashboard, 300,
    );

    expect(context.selectedDuration()).toBe(180);
  });

  it('locks duration during dashboard operations', () => {
    const context = create();
    context.working.set(true);

    RushDashboard.prototype.selectDuration.call(
      context as unknown as RushDashboard, 300,
    );

    expect(context.selectedDuration()).toBe(180);
  });

  it('locks duration during store operations', () => {
    const context = create();
    context.store.busy.set(true);

    RushDashboard.prototype.selectDuration.call(
      context as unknown as RushDashboard, 300,
    );

    expect(context.selectedDuration()).toBe(180);
  });

  it('locks duration while an operation is pending', () => {
    const context = create();
    context.store.pending.set({ operationId: 'pending' });

    RushDashboard.prototype.selectDuration.call(
      context as unknown as RushDashboard, 300,
    );

    expect(context.selectedDuration()).toBe(180);
  });

  it('updates the leaderboard period', () => {
    const context = create();

    RushDashboard.prototype.selectPeriod.call(
      context as unknown as RushDashboard, 'weekly',
    );

    expect(context.period()).toBe('weekly');
  });
});
