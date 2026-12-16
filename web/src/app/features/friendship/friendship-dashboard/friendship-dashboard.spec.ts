import { signal } from '@angular/core';
import { vi } from 'vitest';
import { FriendshipDashboard } from './friendship-dashboard';

describe('FriendshipDashboard interactions', () => {
  it('updates the search query from an input', () => {
    const context = {
      query: signal(''),
    };

    const input = document.createElement('input');
    input.value = 'Player';

    const event = {
      target: input,
    } as unknown as Event;

    FriendshipDashboard.prototype.updateQuery.call(
      context as unknown as FriendshipDashboard,
      event,
    );

    expect(context.query()).toBe('Player');
  });

  it('ignores events from unrelated elements', () => {
    const context = {
      query: signal('original'),
    };

    const event = {
      target: document.createElement('div'),
    } as unknown as Event;

    FriendshipDashboard.prototype.updateQuery.call(
      context as unknown as FriendshipDashboard,
      event,
    );

    expect(context.query()).toBe('original');
  });

  it('ignores events without a target', () => {
    const context = {
      query: signal('original'),
    };

    FriendshipDashboard.prototype.updateQuery.call(
      context as unknown as FriendshipDashboard,
      new Event('input'),
    );

    expect(context.query()).toBe('original');
  });

  it('clears user detail state when closed', () => {
    const context = {
      detailRevision: 1,
      selectedUser: signal<unknown>({ username: 'Player' }),
      detailLoading: signal(true),
      store: {
        invalidateRelationship: vi.fn(),
      },
    };

    FriendshipDashboard.prototype.closeUser.call(
      context as unknown as FriendshipDashboard,
    );

    expect(context.selectedUser()).toBeNull();
    expect(context.detailLoading()).toBe(false);
    expect(context.detailRevision).toBe(2);
    expect(context.store.invalidateRelationship)
      .toHaveBeenCalledTimes(1);
  });

  it('generates uppercase initials', () => {
    expect(
      FriendshipDashboard.prototype.initials('player'),
    ).toBe('PL');
  });

  it('trims usernames before generating initials', () => {
    expect(
      FriendshipDashboard.prototype.initials('  player  '),
    ).toBe('PL');
  });

  it('supports single-character usernames', () => {
    expect(
      FriendshipDashboard.prototype.initials('a'),
    ).toBe('A');
  });

  it('handles blank usernames', () => {
    expect(
      FriendshipDashboard.prototype.initials('   '),
    ).toBe('');
  });
});
