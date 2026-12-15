import {
  computed,
  inject,
  Injectable,
} from '@angular/core';

import { Observable } from 'rxjs';

import { FriendshipApi } from './friendship-api';
import { FeatureStoreScope } from './feature-store-scope';
import { FeatureResource } from './feature-resource';
import { PagedFeatureResource } from './paged-feature-resource';
import { SocialActionResource } from './social-action-resource';

import type {
  BlockedUserListResponse,
  FriendLeaderboardRequest,
  FriendLeaderboardResponse,
  FriendListResponse,
  FriendRequestListResponse,
  SocialPresence,
  SocialPrivacy,
  SocialRelationshipResponse,
  SocialSearchRequest,
  SocialTargetRequest,
  SocialUserSearchResponse,
  UserReportRequest,
} from '../models/friendship';

@Injectable({ providedIn: 'root' })
export class FriendshipStore {
  private readonly api = inject(FriendshipApi);
  private readonly scope = new FeatureStoreScope();

  private readonly action = new SocialActionResource(
    this.scope,
    'friendship.action',
  );

  readonly friends = new PagedFeatureResource<FriendListResponse>(
    this.scope,
    'friendship.friends',
  );

  readonly incomingRequests =
    new PagedFeatureResource<FriendRequestListResponse>(
      this.scope,
      'friendship.incoming',
    );

  readonly outgoingRequests =
    new PagedFeatureResource<FriendRequestListResponse>(
      this.scope,
      'friendship.outgoing',
    );

  readonly blockedUsers =
    new PagedFeatureResource<BlockedUserListResponse>(
      this.scope,
      'friendship.blocked',
    );

  readonly searchResults =
    new PagedFeatureResource<SocialUserSearchResponse>(
      this.scope,
      'friendship.search',
    );

  readonly relationship =
    new FeatureResource<SocialRelationshipResponse>(
      this.scope,
      'friendship.relationship',
    );

  readonly presence =
    new FeatureResource<SocialPresence>(
      this.scope,
      'friendship.presence',
    );

  readonly privacy =
    new FeatureResource<SocialPrivacy>(
      this.scope,
      'friendship.privacy',
    );

  readonly leaderboard =
    new FeatureResource<FriendLeaderboardResponse>(
      this.scope,
      'friendship.leaderboard',
    );

  readonly busy = this.action.busy;
  readonly error = this.action.error;

  readonly friendItems = computed(() =>
    this.friends.data()?.items ?? [],
  );

  readonly incomingItems = computed(() =>
    this.incomingRequests.data()?.items ?? [],
  );

  readonly outgoingItems = computed(() =>
    this.outgoingRequests.data()?.items ?? [],
  );

  readonly blockedItems = computed(() =>
    this.blockedUsers.data()?.items ?? [],
  );

  readonly searchItems = computed(() =>
    this.searchResults.data()?.items ?? [],
  );

  readonly hasNextFriendsPage = computed(() =>
    this.friends.data()?.hasNextPage ?? false,
  );

  readonly hasNextSearchPage = computed(() =>
    this.searchResults.data()?.hasNextPage ?? false,
  );

  loadFriends(page = 1, pageSize = 20) {
    return this.friends.loadPage(
      page,
      pageSize,
      () => this.api.getFriends(page, pageSize),
    );
  }

  loadIncomingRequests(page = 1, pageSize = 20) {
    return this.incomingRequests.loadPage(
      page,
      pageSize,
      () => this.api.getIncomingRequests(page, pageSize),
    );
  }

  loadOutgoingRequests(page = 1, pageSize = 20) {
    return this.outgoingRequests.loadPage(
      page,
      pageSize,
      () => this.api.getOutgoingRequests(page, pageSize),
    );
  }

  loadBlockedUsers(page = 1, pageSize = 20) {
    return this.blockedUsers.loadPage(
      page,
      pageSize,
      () => this.api.getBlockedUsers(page, pageSize),
    );
  }

  searchUsers(request: SocialSearchRequest) {
    const query = request.query.trim();

    if (!query) {
      this.searchResults.reset();
      return Promise.resolve(null);
    }

    const page = request.page ?? 1;
    const pageSize = request.pageSize ?? 20;

    return this.searchResults.loadPage(
      page,
      pageSize,
      () => this.api.searchUsers({
        ...request,
        query,
        page,
        pageSize,
      }),
      query,
    );
  }

  readonly hasNextIncomingPage =
    this.incomingRequests.hasNextPage;

  readonly hasNextOutgoingPage =
    this.outgoingRequests.hasNextPage;

  readonly hasNextBlockedPage =
    this.blockedUsers.hasNextPage;

  loadMoreFriends() {
    const page = this.friends.nextPage();

    return page === null
      ? Promise.resolve(null)
      : this.loadFriends(
          page,
          this.friends.data()?.pageSize ?? 20,
        );
  }

  loadMoreIncomingRequests() {
    const page = this.incomingRequests.nextPage();

    return page === null
      ? Promise.resolve(null)
      : this.loadIncomingRequests(
          page,
          this.incomingRequests.data()?.pageSize ?? 20,
        );
  }

  loadMoreOutgoingRequests() {
    const page = this.outgoingRequests.nextPage();

    return page === null
      ? Promise.resolve(null)
      : this.loadOutgoingRequests(
          page,
          this.outgoingRequests.data()?.pageSize ?? 20,
        );
  }

  loadMoreBlockedUsers() {
    const page = this.blockedUsers.nextPage();

    return page === null
      ? Promise.resolve(null)
      : this.loadBlockedUsers(
          page,
          this.blockedUsers.data()?.pageSize ?? 20,
        );
  }

  loadMoreSearchResults(request: SocialSearchRequest) {
    const page = this.searchResults.nextPage();

    return page === null
      ? Promise.resolve(null)
      : this.searchUsers({
          ...request,
          page,
          pageSize:
            this.searchResults.data()?.pageSize ?? 20,
        });
  }

  clearSearch(): void {
    this.searchResults.reset();
  }

  loadRelationship(target: SocialTargetRequest) {
    return this.relationship.load(() =>
      this.api.getRelationship(target),
    );
  }

  loadPresence(target: SocialTargetRequest) {
    return this.presence.load(() =>
      this.api.getPresence(target),
    );
  }

  loadPrivacy() {
    return this.privacy.load(() =>
      this.api.getPrivacy(),
    );
  }

  loadLeaderboard(request: FriendLeaderboardRequest = {}) {
    return this.leaderboard.load(() =>
      this.api.getLeaderboard(request),
    );
  }

  sendRequest(target: SocialTargetRequest) {
    return this.mutate(() =>
      this.api.sendRequest(target),
    );
  }

  acceptRequest(requestId: string) {
    return this.mutate(() =>
      this.api.acceptRequest(requestId),
    );
  }

  rejectRequest(requestId: string) {
    return this.mutate(() =>
      this.api.rejectRequest(requestId),
    );
  }

  cancelRequest(requestId: string) {
    return this.mutate(() =>
      this.api.cancelRequest(requestId),
    );
  }

  removeFriend(target: SocialTargetRequest) {
    return this.mutate(() =>
      this.api.removeFriend(target),
    );
  }

  blockUser(target: SocialTargetRequest) {
    return this.mutate(() =>
      this.api.blockUser(target),
    );
  }

  unblockUser(target: SocialTargetRequest) {
    return this.mutate(() =>
      this.api.unblockUser(target),
    );
  }

  reportUser(request: UserReportRequest) {
    return this.action.execute(() =>
      this.api.reportUser(request),
    );
  }

  updatePrivacy(request: SocialPrivacy) {
    return this.action.execute(
      () => this.api.updatePrivacy(request),
      () => {
        this.privacy.reset();
        this.presence.reset();
        this.relationship.reset();

        void this.loadPrivacy();
      },
    );
  }

  refreshLists() {
    return Promise.all([
      this.loadFriends(),
      this.loadIncomingRequests(),
      this.loadOutgoingRequests(),
      this.loadBlockedUsers(),
    ]);
  }

  invalidateRelationship(): void {
    this.relationship.reset();
    this.presence.reset();
  }

  invalidatePresence(): void {
    this.presence.reset();
  }

  invalidateLeaderboard(): void {
    this.leaderboard.reset();
  }

  invalidateSearch(): void {
    this.searchResults.reset();
  }

  reset(): void {
    this.scope.reset();

    this.friends.reset();
    this.incomingRequests.reset();
    this.outgoingRequests.reset();
    this.blockedUsers.reset();
    this.searchResults.reset();
    this.relationship.reset();
    this.presence.reset();
    this.privacy.reset();
    this.leaderboard.reset();
  }

  private mutate<T>(request: () => Observable<T>) {
    return this.action.execute(
      request,
      () => {
        this.friends.reset();
        this.incomingRequests.reset();
        this.outgoingRequests.reset();
        this.blockedUsers.reset();
        this.searchResults.reset();
        this.leaderboard.reset();

        this.invalidateRelationship();

        void this.refreshLists();
      },
    );
  }
}
