import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { of, Subject } from 'rxjs';
import { vi } from 'vitest';

import { MessagingStore } from './messaging-store';
import { MessagingApi } from './messaging-api';
import { AuthSessionStore } from './auth-session-store';

describe('MessagingStore', () => {
  let store: MessagingStore;

  const generation = signal(1);
  const authenticated = signal(true);

  const page = {
    page: 1,
    pageSize: 20,
    hasNextPage: false,
    items: [],
  };

  const api = {
    getConversations: vi.fn(),
    getConversation: vi.fn(),
    getMessages: vi.fn(),
    syncMessages: vi.fn(),
    sendMessage: vi.fn(),
  };

  beforeEach(() => {
    vi.resetAllMocks();

    generation.set(1);
    authenticated.set(true);

    api.getConversations.mockReturnValue(of(page));

    TestBed.configureTestingModule({
      providers: [
        MessagingStore,
        { provide: MessagingApi, useValue: api },
        {
          provide: AuthSessionStore,
          useValue: {
            generation,
            isAuthenticated: authenticated,
          },
        },
      ],
    });

    store = TestBed.inject(MessagingStore);
  });

  it('starts without an active conversation', () => {
    expect(store.activeConversationId()).toBeNull();
    expect(store.messages()).toEqual([]);
  });

  it('starts without a pending message', () => {
    expect(store.pendingSend()).toBeNull();
    expect(store.canRetrySend()).toBe(false);
  });

  it('prevents sending without an active conversation', () => {
    expect(store.canSend()).toBe(false);
  });

  it('starts with zero unread counters', () => {
    expect(store.unreadCount()).toBe(0);
    expect(store.pendingRequestCount()).toBe(0);
  });

  it('starts with an empty conversation list', () => {
    expect(store.conversationItems()).toEqual([]);
  });

  it('does not load history without a conversation', async () => {
    await store.loadHistory();

    expect(api.getMessages).not.toHaveBeenCalled();
    expect(store.messages()).toEqual([]);
  });

  it('does not synchronize without a conversation', async () => {
    await store.syncMessages();

    expect(api.syncMessages).not.toHaveBeenCalled();
  });

  it('does not expose previous account conversation data', async () => {
    await store.conversations.load(
      () => api.getConversations(),
    );

    expect(store.conversations.data()).not.toBeNull();

    generation.set(2);

    expect(store.conversations.data()).toBeNull();
    expect(store.conversationItems()).toEqual([]);
  });

  it('ignores delayed responses from previous accounts', async () => {
    const response = new Subject<typeof page>();

    const pending = store.conversations.load(
      () => response,
    );

    generation.set(2);

    response.next(page);
    response.complete();

    await pending;

    expect(store.conversations.data()).toBeNull();
  });

  it('clears conversation resources on reset', async () => {
    await store.conversations.load(
      () => api.getConversations(),
    );

    store.reset();

    expect(store.conversations.data()).toBeNull();
    expect(store.activeConversationId()).toBeNull();
    expect(store.messages()).toEqual([]);
    expect(store.pendingSend()).toBeNull();
  });

  it('invalidates conversation context on reset', () => {
    const previous = store.conversationContextVersion;

    store.reset();

    expect(store.conversationContextVersion)
      .toBeGreaterThan(previous);
  });
});
