import { signal } from '@angular/core';
import { RushDashboard } from './rush-dashboard';

describe('RushDashboard navigation', () => {
  it('keeps an active session when cancelled and prevents duplicate requests', async () => {
    const dialog = document.createElement('dialog');
    dialog.showModal = vi.fn();
    const abandon = vi.fn().mockResolvedValue({ status: 5, sessionId: 'id' });
    const page = {
      active: signal(true), session: () => ({ sessionId: 'id' }),
      auth: { generation: () => 1 }, leaveDialog: () => ({ nativeElement: dialog }),
      store: { abandon, busy: () => false }, restoringSession: () => false,
      persistActiveSession: vi.fn(),
    };
    const leave = () => RushDashboard.prototype.canLeave.call(page as unknown as RushDashboard);
    const first = leave();
    expect(await leave()).toBe(false);
    dialog.dispatchEvent(new Event('close'));
    expect(await first).toBe(false);
    expect(abandon).not.toHaveBeenCalled();
    const second = leave();
    dialog.returnValue = 'leave';
    dialog.dispatchEvent(new Event('close'));
    expect(await second).toBe(true);
    expect(abandon).toHaveBeenCalledTimes(1);
    page.active.set(false);
    expect(await leave()).toBe(true);
    expect(dialog.showModal).toHaveBeenCalledTimes(2);
  });
});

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
