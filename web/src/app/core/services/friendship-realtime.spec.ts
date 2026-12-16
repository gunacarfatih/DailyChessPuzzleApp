import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { Subject } from 'rxjs';
import { vi } from 'vitest';

import { AuthSessionStore } from './auth-session-store';
import { FriendshipStore } from './friendship-store';
import { FriendshipRealtime } from './friendship-realtime';
import { SocialSignalr } from './social-signalr';

import {
  SocialRealtimeEventType,
} from '../models/social-realtime-event';

describe('FriendshipRealtime', () => {
  let service: FriendshipRealtime;

  const generation = signal(1);
  const authenticated = signal(false);

  let events: Subject<{ type: SocialRealtimeEventType }>;
  let restored: Subject<void>;

  const loadFriends = vi.fn(async () => ({}));

  beforeEach(() => {
    vi.useFakeTimers();
    vi.clearAllMocks();

    generation.set(1);
    authenticated.set(false);

    events = new Subject();
    restored = new Subject();

    TestBed.configureTestingModule({
      providers: [
        FriendshipRealtime,
        {
          provide: AuthSessionStore,
          useValue: {
            generation,
            isAuthenticated: authenticated,
          },
        },
        {
          provide: FriendshipStore,
          useValue: { loadFriends },
        },
        {
          provide: SocialSignalr,
          useValue: {
            events$: events.asObservable(),
            restored$: restored.asObservable(),
          },
        },
      ],
    });

    service = TestBed.inject(FriendshipRealtime);
  });

  afterEach(() => {
    TestBed.resetTestingModule();
    vi.clearAllTimers();
    vi.useRealTimers();
  });

  it('starts with zero revisions', () => {
    expect(service.detailRevision()).toBe(0);
    expect(service.searchRevision()).toBe(0);
    expect(service.leaderboardRevision()).toBe(0);
  });

  it('ignores explicit refresh for guests', async () => {
    service.refresh();

    await vi.advanceTimersByTimeAsync(2000);

    expect(loadFriends).not.toHaveBeenCalled();
    expect(service.detailRevision()).toBe(0);
  });

  it('ignores friendship events for guests', async () => {
    events.next({
      type: SocialRealtimeEventType.FriendsChanged,
    });

    await vi.advanceTimersByTimeAsync(2000);

    expect(loadFriends).not.toHaveBeenCalled();
  });

  it('ignores restoration events for guests', async () => {
    restored.next();

    await vi.advanceTimersByTimeAsync(2000);

    expect(loadFriends).not.toHaveBeenCalled();
  });

  it('does not refresh friendship data for message events', async () => {
    authenticated.set(true);

    events.next({
      type: SocialRealtimeEventType.MessagesChanged,
    });

    await vi.advanceTimersByTimeAsync(2000);

    expect(loadFriends).not.toHaveBeenCalled();
    expect(service.searchRevision()).toBe(0);
  });
});
