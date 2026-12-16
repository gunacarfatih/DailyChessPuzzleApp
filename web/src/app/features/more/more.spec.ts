import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';

import { More } from './more';

import {
  AuthSessionStore,
} from '../../core/services/auth-session-store';

import {
  FriendshipStore,
} from '../../core/services/friendship-store';

import {
  MessagingStore,
} from '../../core/services/messaging-store';

describe('More', () => {
  let component: More;

  const authenticated = signal(true);
  const incomingItems = signal<unknown[]>([]);
  const unreadCount = signal(0);
  const pendingRequestCount = signal(0);

  beforeEach(() => {
    authenticated.set(true);
    incomingItems.set([]);
    unreadCount.set(0);
    pendingRequestCount.set(0);

    TestBed.configureTestingModule({
      providers: [
        {
          provide: AuthSessionStore,
          useValue: {
            isAuthenticated: authenticated,
          },
        },
        {
          provide: FriendshipStore,
          useValue: { incomingItems },
        },
        {
          provide: MessagingStore,
          useValue: {
            unreadCount,
            pendingRequestCount,
          },
        },
      ],
    });

    component = TestBed.runInInjectionContext(
      () => new More(),
    );
  });

  it('exposes four menu destinations', () => {
    expect(component.items.map(item => item.route))
      .toEqual([
        '/profile',
        '/friends',
        '/messages',
        '/settings',
      ]);
  });

  it('keeps settings available to guests', () => {
    expect(component.items.find(
      item => item.route === '/settings',
    )?.requiresAuth).toBe(false);
  });

  it('requires authentication for private destinations', () => {
    expect(component.items.filter(
      item => item.requiresAuth,
    ).map(item => item.route)).toEqual([
      '/profile',
      '/friends',
      '/messages',
    ]);
  });

  it('calculates friendship notifications reactively', () => {
    incomingItems.set([{}, {}, {}]);

    expect(component.notificationCount('/friends')).toBe(3);

    incomingItems.set([{}]);

    expect(component.notificationCount('/friends')).toBe(1);
  });

  it('combines unread messages and pending requests', () => {
    unreadCount.set(5);
    pendingRequestCount.set(2);

    expect(component.notificationCount('/messages')).toBe(7);
    expect(component.notificationCount('/settings')).toBe(0);
  });
});
