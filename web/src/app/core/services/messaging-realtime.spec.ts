import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { Subject } from 'rxjs';
import { vi } from 'vitest';

import { AuthSessionStore } from './auth-session-store';
import { MessagingStore } from './messaging-store';
import { MessagingRealtime } from './messaging-realtime';
import { SocialSignalr } from './social-signalr';

import {
  MessagingEventType,
} from '../models/messaging';

import {
  SocialRealtimeEventType,
} from '../models/social-realtime-event';

describe('MessagingRealtime', () => {
  let service: MessagingRealtime;

  const generation = signal(1);
  const authenticated = signal(true);

  const activeConversationId = signal<string | null>(null);

  const busy = signal(false);

  const conversationId =
    '12345678-1234-4234-8234-123456789abc';

  let events: Subject<{
    type: MessagingEventType;
    conversationId: string;
  }>;

  let socialEvents: Subject<{
    type: SocialRealtimeEventType;
  }>;

  let restored: Subject<void>;

  const store = {
    conversationContextVersion: 1,
    activeConversationId,
    busy,
    loadingHistory: () => false,
    synchronizing: () => false,
    loadConversations: vi.fn(async () => ({})),
    loadUnread: vi.fn(async () => ({})),
    loadIncomingRequests: vi.fn(async () => ({})),
    loadOutgoingRequests: vi.fn(async () => ({})),
    loadConversation: vi.fn(async () => ({})),
    synchronizeAllMessages: vi.fn(async () => true),
  };

  beforeEach(() => {
    vi.useFakeTimers();
    vi.clearAllMocks();

    generation.set(1);
    authenticated.set(true);
    activeConversationId.set(null);
    busy.set(false);

    events = new Subject();
    socialEvents = new Subject();
    restored = new Subject();

    TestBed.configureTestingModule({
      providers: [
        MessagingRealtime,
        {
          provide: AuthSessionStore,
          useValue: {
            generation,
            isAuthenticated: authenticated,
          },
        },
        {
          provide: MessagingStore,
          useValue: store,
        },
        {
          provide: SocialSignalr,
          useValue: {
            messagingEvents$: events.asObservable(),
            events$: socialEvents.asObservable(),
            restored$: restored.asObservable(),
          },
        },
      ],
    });

    service = TestBed.inject(MessagingRealtime);
  });

  afterEach(() => {
    TestBed.resetTestingModule();
    vi.clearAllTimers();
    vi.useRealTimers();
  });

  it('ignores invalidation for guests', async () => {
    authenticated.set(false);

    service.invalidateAll();

    await vi.advanceTimersByTimeAsync(1000);

    expect(store.loadConversations).not.toHaveBeenCalled();
    expect(store.loadUnread).not.toHaveBeenCalled();
  });

  it('refreshes unread counters for unread events', async () => {
    events.next({
      type: MessagingEventType.UnreadCountChanged,
      conversationId,
    });

    await vi.advanceTimersByTimeAsync(300);

    expect(store.loadUnread).toHaveBeenCalledTimes(1);
    expect(store.loadConversations).not.toHaveBeenCalled();
  });

  it('refreshes inbox for new messages', async () => {
    events.next({
      type: MessagingEventType.MessageCreated,
      conversationId,
    });

    await vi.advanceTimersByTimeAsync(300);

    expect(store.loadConversations).toHaveBeenCalledTimes(1);
    expect(store.loadUnread).toHaveBeenCalledTimes(1);
  });

  it('does not synchronize an inactive conversation', async () => {
    events.next({
      type: MessagingEventType.MessageCreated,
      conversationId,
    });

    await vi.advanceTimersByTimeAsync(300);

    expect(store.synchronizeAllMessages)
      .not.toHaveBeenCalled();
  });

  it('ignores typing events outside the active conversation', async () => {
    events.next({
      type: MessagingEventType.TypingChanged,
      conversationId,
    });

    await vi.advanceTimersByTimeAsync(1000);

    expect(store.loadConversations).not.toHaveBeenCalled();
    expect(store.loadUnread).not.toHaveBeenCalled();
  });

  it('ignores unrelated social events', async () => {
    socialEvents.next({
      type: SocialRealtimeEventType.FriendsChanged,
    });

    await vi.advanceTimersByTimeAsync(1000);

    expect(store.loadConversations).not.toHaveBeenCalled();
  });

  it('coalesces repeated unread events', async () => {
    for (let index = 0; index < 10; index++) {
      events.next({
        type: MessagingEventType.UnreadCountChanged,
        conversationId,
      });
    }

    await vi.advanceTimersByTimeAsync(300);

    expect(store.loadUnread).toHaveBeenCalledTimes(1);
  });
});
