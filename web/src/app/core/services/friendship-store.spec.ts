import { signal } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { of, Subject } from 'rxjs';
import { vi } from 'vitest';

import { FriendshipStore } from './friendship-store';
import { FriendshipApi } from './friendship-api';
import { AuthSessionStore } from './auth-session-store';

describe('FriendshipStore', () => {
  let store: FriendshipStore;

  const generation = signal(1);
  const authenticated = signal(true);

  const page = {
    page: 1,
    pageSize: 20,
    hasNextPage: false,
    items: [],
  };

  const api = {
    getFriends: vi.fn(),
    getIncomingRequests: vi.fn(),
    getOutgoingRequests: vi.fn(),
    getBlockedUsers: vi.fn(),
    searchUsers: vi.fn(),
  };

  beforeEach(() => {
    vi.resetAllMocks();

    generation.set(1);
    authenticated.set(true);

    api.getFriends.mockReturnValue(of(page));
    api.searchUsers.mockReturnValue(of(page));

    TestBed.configureTestingModule({
      providers: [
        FriendshipStore,
        { provide: FriendshipApi, useValue: api },
        {
          provide: AuthSessionStore,
          useValue: {
            generation,
            isAuthenticated: authenticated,
          },
        },
      ],
    });

    store = TestBed.inject(FriendshipStore);
  });

  it('starts with empty social lists', () => {
    expect(store.friendItems()).toEqual([]);
    expect(store.incomingItems()).toEqual([]);
    expect(store.outgoingItems()).toEqual([]);
    expect(store.blockedItems()).toEqual([]);
    expect(store.searchItems()).toEqual([]);
  });

  it('starts without additional pages', () => {
    expect(store.hasNextFriendsPage()).toBe(false);
    expect(store.hasNextSearchPage()).toBe(false);
  });

  it('loads the default friends page', async () => {
    await store.loadFriends();

    expect(api.getFriends).toHaveBeenCalledWith(1, 20);
    expect(store.friends.data()).toEqual(page);
  });

  it('supports explicit pagination', async () => {
    api.getFriends.mockReturnValueOnce(of({
      ...page,
      page: 1,
      pageSize: 30,
      hasNextPage: true,
      items: [{
        publicId: 'player-1',
        username: 'Player',
        countryCode: 'TR',
      }],
    }));

    await store.loadFriends(1, 30);

    api.getFriends.mockReturnValueOnce(of({
      ...page,
      page: 2,
      pageSize: 30,
    }));

    await store.loadFriends(2, 30);

    expect(api.getFriends).toHaveBeenCalledWith(1, 30);
    expect(api.getFriends).toHaveBeenCalledWith(2, 30);
  });

  it('does not load more when no next page exists', async () => {
    await store.loadFriends();

    api.getFriends.mockClear();

    expect(await store.loadMoreFriends()).toBeNull();
    expect(api.getFriends).not.toHaveBeenCalled();
  });

  it('rejects blank search queries', async () => {
    expect(await store.searchUsers({
      query: '   ',
    })).toBeNull();

    expect(api.searchUsers).not.toHaveBeenCalled();
  });

  it('normalizes search queries and default pagination', async () => {
    await store.searchUsers({
      query: '  player  ',
    });

    expect(api.searchUsers).toHaveBeenCalledWith({
      query: 'player',
      page: 1,
      pageSize: 20,
    });
  });

  it('preserves explicit search pagination', async () => {
    api.searchUsers.mockReturnValueOnce(of({
      ...page,
      page: 1,
      pageSize: 10,
      hasNextPage: true,
      items: [{
        publicId: 'player-1',
        username: 'Player',
        countryCode: 'TR',
      }],
    }));

    await store.searchUsers({
      query: 'player',
      page: 1,
      pageSize: 10,
    });

    api.searchUsers.mockReturnValueOnce(of({
      ...page,
      page: 2,
      pageSize: 10,
    }));

    await store.searchUsers({
      query: 'player',
      page: 2,
      pageSize: 10,
    });

    expect(api.searchUsers).toHaveBeenCalledWith({
      query: 'player',
      page: 2,
      pageSize: 10,
    });
  });

  it('clears search results when query becomes blank', async () => {
    await store.searchUsers({ query: 'player' });

    expect(store.searchResults.data()).not.toBeNull();

    await store.searchUsers({ query: '' });

    expect(store.searchResults.data()).toBeNull();
  });

  it('hides previous account data after account change', async () => {
    await store.loadFriends();

    generation.set(2);

    expect(store.friends.data()).toBeNull();
    expect(store.friendItems()).toEqual([]);
  });

  it('rejects stale search results after account change', async () => {
    const response = new Subject<typeof page>();

    api.searchUsers.mockReturnValue(response);

    const pending = store.searchUsers({ query: 'player' });

    generation.set(2);

    response.next(page);
    response.complete();

    await pending;

    expect(store.searchResults.data()).toBeNull();
  });

  it('clears loaded resources on reset', async () => {
    await store.loadFriends();
    await store.searchUsers({ query: 'player' });

    store.reset();

    expect(store.friends.data()).toBeNull();
    expect(store.searchResults.data()).toBeNull();
  });
});
