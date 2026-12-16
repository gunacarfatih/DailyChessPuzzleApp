import { map, of } from 'rxjs';
import {
  isSocialPresenceBatch,
  type SocialPresenceBatchItem,
} from '../models/social-presence-batch';

import {
  isBlockedUserListResponse,
  isFriendLeaderboardResponse,
  isFriendListResponse,
  isFriendRequestListResponse,
  isFriendRequestResponse,
  isSocialCompleted,
  isSocialPresence,
  isSocialPrivacy,
  isSocialRelationshipResponse,
  isSocialUserSearchResponse,
  isUserReportResponse,
} from '../models/friendship-response-validation';

import { Injectable, inject } from '@angular/core';

import { FeatureApi } from './feature-api';
import { ApiEndpoints } from '../constants/api-endpoints';

import type {
  SocialTargetRequest,
  SocialPrivacy,
  UserReportRequest,
  SocialSearchRequest,
  FriendLeaderboardRequest,
} from '../models/friendship';

@Injectable({ providedIn: 'root' })
export class FriendshipApi {
  private readonly api = inject(FeatureApi);
  private readonly endpoints = ApiEndpoints.friendship;

  getFriends(page = 1, pageSize = 20) {
    return this.api.get(
      this.endpoints.friends,
      isFriendListResponse,
      { page, pageSize },
    );
  }

  removeFriend(target: SocialTargetRequest) {
    return this.api.post(
      this.endpoints.removeFriend,
      target,
      isSocialCompleted,
    );
  }

  sendRequest(target: SocialTargetRequest) {
    return this.api.post(
      this.endpoints.friendRequests,
      target,
      isFriendRequestResponse,
    );
  }

  getIncomingRequests(page = 1, pageSize = 20) {
    return this.api.get(
      this.endpoints.incomingRequests,
      isFriendRequestListResponse,
      { page, pageSize },
    );
  }

  getOutgoingRequests(page = 1, pageSize = 20) {
    return this.api.get(
      this.endpoints.outgoingRequests,
      isFriendRequestListResponse,
      { page, pageSize },
    );
  }

  acceptRequest(requestId: string) {
    return this.api.post(
      this.endpoints.acceptRequest(requestId),
      null,
      isFriendRequestResponse,
    );
  }

  rejectRequest(requestId: string) {
    return this.api.post(
      this.endpoints.rejectRequest(requestId),
      null,
      isFriendRequestResponse,
    );
  }

  cancelRequest(requestId: string) {
    return this.api.post(
      this.endpoints.cancelRequest(requestId),
      null,
      isFriendRequestResponse,
    );
  }

  getBlockedUsers(page = 1, pageSize = 20) {
    return this.api.get(
      this.endpoints.blocks,
      isBlockedUserListResponse,
      { page, pageSize },
    );
  }

  blockUser(target: SocialTargetRequest) {
    return this.api.post(
      this.endpoints.blocks,
      target,
      isSocialCompleted,
    );
  }

  unblockUser(target: SocialTargetRequest) {
    return this.api.post(
      this.endpoints.unblock,
      target,
      isSocialCompleted,
    );
  }

  searchUsers(query: SocialSearchRequest) {
    return this.api.get(
      this.endpoints.searchUsers,
      isSocialUserSearchResponse,
      { ...query },
    );
  }

  getRelationship(target: SocialTargetRequest) {
    return this.api.post(
      this.endpoints.relationship,
      target,
      isSocialRelationshipResponse,
    );
  }

  getPresenceBatch(
    targets: readonly SocialTargetRequest[],
  ) {
    if (targets.length === 0) {
      return of([] as readonly SocialPresenceBatchItem[]);
    }

    if (targets.length > 50) {
      throw new RangeError('Maximum 50 presence targets.');
    }

    const requestedIds = new Set(
      targets.map(target => target.publicId),
    );

    return this.api.post(
      `${this.endpoints.presence}/batch`,
      { targets },
      isSocialPresenceBatch,
    ).pipe(
      map(items => {
        if (items.some(item => !requestedIds.has(item.publicId))) {
          throw new Error('Unexpected presence target.');
        }

        return items;
      }),
    );
  }

  getPresence(target: SocialTargetRequest) {
    return this.api.post(
      this.endpoints.presence,
      target,
      isSocialPresence,
    );
  }

  reportUser(request: UserReportRequest) {
    return this.api.post(
      this.endpoints.reportUser,
      request,
      isUserReportResponse,
    );
  }

  getPrivacy() {
    return this.api.get(
      this.endpoints.privacy,
      isSocialPrivacy,
    );
  }

  updatePrivacy(request: SocialPrivacy) {
    return this.api.put(
      this.endpoints.privacy,
      request,
      isSocialPrivacy,
    );
  }

  getLeaderboard(query: FriendLeaderboardRequest = {}) {
    return this.api.get(
      this.endpoints.leaderboard,
      isFriendLeaderboardResponse,
      {
        mode: 'daily',
        period: 'daily',
        limit: 100,
        ...query,
      },
    );
  }
}
