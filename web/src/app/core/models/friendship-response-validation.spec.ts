import {
  isSocialUser,
  isSocialPage,
  isSocialCompleted,
  isFriendRequestResponse,
  isSocialRelationshipResponse,
} from './friendship-response-validation';

describe('Friendship response validation', () => {
  const user = {
    publicId: 'player-1',
    username: 'Player',
    countryCode: 'TR',
  };

  const page = {
    page: 1,
    pageSize: 20,
    hasNextPage: false,
    items: [user],
  };

  const request = {
    requestId: '12345678-1234-4234-8234-123456789abc',
    status: 1,
    createdAtUtc: '2026-12-16T09:00:00Z',
    expiresAtUtc: '2026-12-17T09:00:00Z',
    respondedAtUtc: null,
  };

  const relationship = {
    status: 0,
    pendingRequestId: null,
    friendsSinceUtc: null,
    canSendFriendRequest: true,
    canSendMessageRequest: true,
    canSendBattleInvite: false,
  };

  it('accepts valid social user', () => {
    expect(isSocialUser(user)).toBe(true);
  });

  it('accepts nullable country', () => {
    expect(isSocialUser({
      ...user, countryCode: null,
    })).toBe(true);
  });

  it('rejects empty username', () => {
    expect(isSocialUser({
      ...user, username: '',
    })).toBe(false);
  });

  it('rejects missing public identifier', () => {
    expect(isSocialUser({
      username: 'Player', countryCode: null,
    })).toBe(false);
  });

  it('accepts valid page', () => {
    expect(isSocialPage(page, isSocialUser)).toBe(true);
  });

  it('rejects zero page', () => {
    expect(isSocialPage({
      ...page, page: 0,
    }, isSocialUser)).toBe(false);
  });

  it('rejects invalid nested user', () => {
    expect(isSocialPage({
      ...page, items: [{}],
    }, isSocialUser)).toBe(false);
  });

  it('accepts completed operation', () => {
    expect(isSocialCompleted({ completed: true })).toBe(true);
  });

  it('rejects incomplete operation', () => {
    expect(isSocialCompleted({ completed: false })).toBe(false);
  });

  it('accepts valid friend request', () => {
    expect(isFriendRequestResponse(request)).toBe(true);
  });

  it('rejects unknown request status', () => {
    expect(isFriendRequestResponse({
      ...request, status: 99,
    })).toBe(false);
  });

  it('rejects invalid request identifier', () => {
    expect(isFriendRequestResponse({
      ...request, requestId: 'invalid',
    })).toBe(false);
  });

  it('accepts relationship allowing message requests', () => {
    expect(isSocialRelationshipResponse(relationship)).toBe(true);
  });

  it('rejects invalid permission flag', () => {
    expect(isSocialRelationshipResponse({
      ...relationship, canSendMessageRequest: 1,
    })).toBe(false);
  });
});
