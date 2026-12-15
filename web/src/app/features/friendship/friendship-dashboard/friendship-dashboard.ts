import { inject as w117Inject } from '@angular/core';
import { toSignal as w117ToSignal } from '@angular/core/rxjs-interop';
import { TranslocoService as W117TranslocoService } from '@jsverse/transloco';
import { featureLocale } from '../../../core/i18n/feature-locale';
import { featureErrorTranslationKey } from '../../../core/i18n/feature-error-localization';
import { TranslocoPipe, TranslocoService } from '@jsverse/transloco';
import {
  ChangeDetectionStrategy,
  Component,
  DestroyRef,
  effect,
  inject,
  signal,
  untracked,
} from '@angular/core';

import { DatePipe, DecimalPipe } from '@angular/common';

import { FriendshipStore } from '../../../core/services/friendship-store';
import { FriendshipRealtime } from '../../../core/services/friendship-realtime';
import { AuthSessionStore } from '../../../core/services/auth-session-store';

import {
  SocialRelationshipStatus,
  SocialPresenceStatus,
  SocialAudience,
  UserReportReason,
} from '../../../core/models/friendship';

import type {
  SocialUser,
  SocialTargetRequest,
  SocialPrivacy,
  FriendLeaderboardRequest,
} from '../../../core/models/friendship';

type FriendshipTab =
  | 'friends'
  | 'search'
  | 'incoming'
  | 'outgoing'
  | 'blocked'
  | 'privacy'
  | 'leaderboard';

@Component({
  selector: 'app-friendship-dashboard',
  standalone: true,
  imports: [TranslocoPipe, DatePipe, DecimalPipe],
  templateUrl: './friendship-dashboard.html',
  styleUrl: './friendship-dashboard.scss',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class FriendshipDashboard {
  private readonly w117Translation = w117Inject(W117TranslocoService);

  private readonly w117Language = w117ToSignal(
    this.w117Translation.langChanges$,
    { initialValue: this.w117Translation.getActiveLang() },
  );

  readonly w117Locale = (): string =>
    featureLocale(this.w117Language());

  readonly w117ErrorKey = featureErrorTranslationKey;

  readonly store = inject(FriendshipStore);
  private readonly transloco = inject(TranslocoService);
  readonly auth = inject(AuthSessionStore);

  private readonly destroyRef = inject(DestroyRef);
  private readonly realtime = inject(FriendshipRealtime);

  readonly relationshipStatus = SocialRelationshipStatus;

  readonly tabs: readonly {
    value: FriendshipTab;
    label: string;
  }[] = [
    { value: 'friends', label: 'webFriendMyFriends' },
    { value: 'search', label: 'webFriendSearchUsers' },
    { value: 'incoming', label: 'webFriendIncoming' },
    { value: 'outgoing', label: 'webFriendOutgoing' },
    { value: 'blocked', label: 'webFriendBlockedUsers' },
    { value: 'privacy', label: 'webFriendPrivacy' },
    { value: 'leaderboard', label: 'webFriendLeaderboard' },
  ];

  readonly tab = signal<FriendshipTab>('friends');
  readonly query = signal('');
  readonly submittedQuery = signal('');

  readonly selectedUser = signal<SocialUser | null>(null);
  readonly message = signal('');
  readonly detailLoading = signal(false);

  readonly privacyDraft = signal<SocialPrivacy | null>(null);
  readonly privacyDirty = signal(false);
  readonly privacySaving = signal(false);

  readonly audiences = [
    { value: SocialAudience.Everyone, label: 'webFriendEveryone' },
    { value: SocialAudience.FriendsOnly, label: 'webFriendMyFriends' },
    { value: SocialAudience.Nobody, label: 'webFriendNobody' },
  ] as const;

  readonly privacyFields: readonly {
    key: keyof SocialPrivacy;
    label: string;
    description: string;
  }[] = [
    {
      key: 'friendRequests',
      label: 'webFriendFriendRequests',
      description: 'webFriendFriendRequestsDescription',
    },
    {
      key: 'messages',
      label: 'webFriendMessages',
      description: 'webFriendMessagesDescription',
    },
    {
      key: 'battleInvites',
      label: 'webFriendBattleInvites',
      description: 'webFriendBattleInvitesDescription',
    },
    {
      key: 'onlineStatus',
      label: 'webFriendOnlineStatus',
      description: 'webFriendOnlineDescription',
    },
    {
      key: 'lastSeen',
      label: 'webFriendLastSeen',
      description: 'webFriendLastSeenDescription',
    },
  ];

  readonly reportTarget = signal<SocialUser | null>(null);
  readonly reportReason = signal<UserReportReason>(
    UserReportReason.Harassment,
  );
  readonly reportDescription = signal('');
  readonly reportSubmitting = signal(false);
  readonly reportMaximumLength = 500;

  readonly reportReasons = [
    {
      value: UserReportReason.Harassment,
      label: 'webFriendHarassment',
    },
    {
      value: UserReportReason.Spam,
      label: 'webFriendSpam',
    },
    {
      value: UserReportReason.InappropriateContent,
      label: 'webFriendInappropriate',
    },
    {
      value: UserReportReason.Impersonation,
      label: 'webFriendImpersonation',
    },
    {
      value: UserReportReason.Cheating,
      label: 'webFriendCheating',
    },
    {
      value: UserReportReason.Other,
      label: 'webFriendOther',
    },
  ] as const;

  readonly leaderboardMode = signal<'daily' | 'rush'>('daily');
  readonly leaderboardPeriod = signal('alltime');
  readonly leaderboardDuration = signal<180 | 300>(180);

  readonly leaderboardPeriods = [
    { value: 'daily', label: 'webFriendDaily' },
    { value: 'weekly', label: 'webFriendWeekly' },
    { value: 'monthly', label: 'webFriendMonthly' },
    { value: 'alltime', label: 'webFriendAllTime' },
  ] as const;

  private destroyed = false;
  private detailRevision = 0;

  private liveGeneration = -1;
  private appliedDetailRevision = 0;
  private appliedSearchRevision = 0;
  private appliedLeaderboardRevision = 0;

  constructor() {
    effect(() => {
      const generation = this.auth.generation();
      const authenticated = this.auth.isAuthenticated();

      untracked(() => {
        this.detailRevision++;
        this.selectedUser.set(null);
        this.detailLoading.set(false);
        this.message.set('');
        this.query.set('');
        this.submittedQuery.set('');
        this.tab.set('friends');

        this.privacyDraft.set(null);
        this.privacyDirty.set(false);
        this.privacySaving.set(false);

        this.reportTarget.set(null);
        this.reportReason.set(UserReportReason.Harassment);
        this.reportDescription.set('');
        this.reportSubmitting.set(false);

        this.leaderboardMode.set('daily');
        this.leaderboardPeriod.set('alltime');
        this.leaderboardDuration.set(180);

        this.store.clearSearch();
        this.store.invalidateRelationship();

        if (
          authenticated
          && generation === this.auth.generation()
        ) {
          void this.store.loadFriends();
          void this.store.loadIncomingRequests();
          void this.store.loadOutgoingRequests();
        }
      });
    });

    effect(() => {
      const generation = this.auth.generation();
      const authenticated = this.auth.isAuthenticated();

      const detailRevision = this.realtime.detailRevision();
      const searchRevision = this.realtime.searchRevision();
      const leaderboardRevision =
        this.realtime.leaderboardRevision();

      const selectedUser = this.selectedUser();
      const tab = this.tab();
      const query = this.submittedQuery();

      const busy = this.store.busy();
      const detailLoading = this.detailLoading();
      const searchLoading = this.store.searchResults.loading();
      const leaderboardLoading = this.store.leaderboard.loading();

      untracked(() => {
        if (
          this.destroyed ||
          !authenticated ||
          this.liveGeneration !== generation
        ) {
          this.liveGeneration = generation;
          this.appliedDetailRevision = detailRevision;
          this.appliedSearchRevision = searchRevision;
          this.appliedLeaderboardRevision = leaderboardRevision;
          return;
        }

        if (busy) {
          return;
        }

        if (
          detailRevision !== this.appliedDetailRevision &&
          !detailLoading
        ) {
          this.appliedDetailRevision = detailRevision;

          if (selectedUser) {
            void this.refreshSelectedUser();
          }
        }

        if (
          searchRevision !== this.appliedSearchRevision &&
          !searchLoading
        ) {
          if (!query) {
            this.appliedSearchRevision = searchRevision;
          } else if (tab === 'search') {
            this.appliedSearchRevision = searchRevision;

            void this.store.searchUsers({
              query,
              page: 1,
              pageSize: 20,
            });
          }
        }

        if (
          leaderboardRevision !== this.appliedLeaderboardRevision &&
          !leaderboardLoading &&
          tab === 'leaderboard'
        ) {
          this.appliedLeaderboardRevision = leaderboardRevision;
          void this.loadLeaderboard();
        }
      });
    });

    effect(() => {
      const authenticated = this.auth.isAuthenticated();
      const privacy = this.store.privacy.data();
      const dirty = this.privacyDirty();
      const saving = this.privacySaving();

      untracked(() => {
        if (
          !this.destroyed &&
          authenticated &&
          privacy &&
          !dirty &&
          !saving
        ) {
          this.privacyDraft.set({ ...privacy });
        }
      });
    });

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;
      this.detailRevision++;
      this.store.clearSearch();
      this.store.invalidateRelationship();
    });
  }

  async selectTab(tab: FriendshipTab): Promise<void> {
    if (this.store.busy()) {
      return;
    }

    this.tab.set(tab);
    this.message.set('');

    switch (tab) {
      case 'friends':
        if (!this.store.friends.loading()) {
          await this.store.loadFriends();
        }
        break;

      case 'incoming':
        if (!this.store.incomingRequests.loading()) {
          await this.store.loadIncomingRequests();
        }
        break;

      case 'outgoing':
        if (!this.store.outgoingRequests.loading()) {
          await this.store.loadOutgoingRequests();
        }
        break;

      case 'search':
        break;

      case 'blocked':
        if (!this.store.blockedUsers.loading()) {
          await this.store.loadBlockedUsers();
        }
        break;

      case 'privacy':
        if (!this.privacyDirty()) {
          await this.loadPrivacy();
        }
        break;

      case 'leaderboard':
        await this.loadLeaderboard();
        break;
    }
  }

  updateQuery(event: Event): void {
    const target = event.target;

    if (target instanceof HTMLInputElement) {
      this.query.set(target.value);
    }
  }

  async searchUsers(event?: Event): Promise<void> {
    event?.preventDefault();

    if (
      !this.auth.isAuthenticated()
      || this.store.searchResults.loading()
      || this.store.busy()
    ) {
      return;
    }

    const query = this.query().trim();

    this.message.set('');
    this.submittedQuery.set(query);

    if (!query) {
      this.store.clearSearch();
      return;
    }

    await this.store.searchUsers({
      query,
      page: 1,
      pageSize: 20,
    });
  }

  async loadMoreSearch(): Promise<void> {
    const query = this.submittedQuery();

    if (
      query
      && !this.store.searchResults.loading()
      && this.store.hasNextSearchPage()
    ) {
      await this.store.loadMoreSearchResults({ query });
    }
  }

  clearSearch(): void {
    this.query.set('');
    this.submittedQuery.set('');
    this.store.clearSearch();
  }

  async openUser(user: SocialUser): Promise<void> {
    if (
      !this.auth.isAuthenticated()
      || this.store.busy()
      || this.destroyed
    ) {
      return;
    }

    this.selectedUser.set(user);
    this.message.set('');

    await this.refreshSelectedUser();
  }

  closeUser(): void {
    this.detailRevision++;
    this.selectedUser.set(null);
    this.detailLoading.set(false);
    this.store.invalidateRelationship();
  }

  async refreshSelectedUser(): Promise<void> {
    const user = this.selectedUser();

    if (!user || this.destroyed) {
      return;
    }

    const generation = this.auth.generation();
    const revision = ++this.detailRevision;

    this.detailLoading.set(true);
    this.store.invalidateRelationship();

    try {
      await Promise.all([
        this.store.loadRelationship(this.target(user)),
        this.store.loadPresence(this.target(user)),
      ]);
    } finally {
      if (
        !this.destroyed
        && generation === this.auth.generation()
        && revision === this.detailRevision
      ) {
        this.detailLoading.set(false);
      }
    }
  }

  async sendRequest(): Promise<void> {
    const user = this.selectedUser();

    if (
      !user
      || !this.store.relationship.data()?.canSendFriendRequest
      || this.detailLoading()
    ) {
      return;
    }

    await this.runAction(
      () => this.store.sendRequest(this.target(user)),
      'webFriendRequestSent',
    );
  }

  async acceptRequest(requestId: string): Promise<void> {
    await this.runAction(
      () => this.store.acceptRequest(requestId),
      'webFriendRequestAccepted',
    );
  }

  async rejectRequest(requestId: string): Promise<void> {
    await this.runAction(
      () => this.store.rejectRequest(requestId),
      'webFriendRequestRejected',
    );
  }

  async cancelRequest(requestId: string): Promise<void> {
    await this.runAction(
      () => this.store.cancelRequest(requestId),
      'webFriendRequestCancelled',
    );
  }

  async removeFriend(): Promise<void> {
    const user = this.selectedUser();

    if (
      !user
      || this.store.relationship.data()?.status
        !== SocialRelationshipStatus.Friends
    ) {
      return;
    }

    if (!window.confirm(
      this.transloco.translate('webFriendRemoveConfirm', { username: user.username }),
    )) {
      return;
    }

    await this.runAction(
      () => this.store.removeFriend(this.target(user)),
      'webFriendFriendRemoved',
    );
  }

  async blockSelectedUser(): Promise<void> {
    const user = this.selectedUser();

    if (
      !user
      || this.store.busy()
      || this.detailLoading()
      || !this.auth.isAuthenticated()
    ) {
      return;
    }

    if (!window.confirm(
      this.transloco.translate('webFriendBlockConfirm', { username: user.username }),
    )) {
      return;
    }

    const generation = this.auth.generation();

    await this.runAction(
      () => this.store.blockUser(this.target(user)),
      'webFriendUserBlocked',
    );

    if (
      !this.destroyed
      && generation === this.auth.generation()
      && this.selectedUser()?.publicId === user.publicId
      && !this.store.error()
    ) {
      this.closeUser();
    }
  }

  async unblockUser(user: SocialUser): Promise<void> {
    if (
      this.store.busy()
      || !this.auth.isAuthenticated()
    ) {
      return;
    }

    if (!window.confirm(
      this.transloco.translate('webFriendUnblockConfirm', { username: user.username }),
    )) {
      return;
    }

    await this.runAction(
      () => this.store.unblockUser(this.target(user)),
      'webFriendUserUnblocked',
    );
  }

  relationshipLabel(
    status: SocialRelationshipStatus,
  ): string {
    switch (status) {
      case SocialRelationshipStatus.None:
        return 'webFriendNotFriends';

      case SocialRelationshipStatus.Friends:
        return 'webFriendFriend';

      case SocialRelationshipStatus.OutgoingRequest:
        return 'webFriendPendingOutgoing';

      case SocialRelationshipStatus.IncomingRequest:
        return 'webFriendPendingIncoming';

      case SocialRelationshipStatus.Blocked:
        return 'webFriendBlocked';

      case SocialRelationshipStatus.Unavailable:
        return 'webFriendUnavailable';

      default:
        return 'webFriendUnknown';
    }
  }

  async loadPrivacy(): Promise<void> {
    if (
      this.destroyed
      || !this.auth.isAuthenticated()
      || this.privacySaving()
      || this.store.privacy.loading()
    ) {
      return;
    }

    const generation = this.auth.generation();

    const result = await this.store.loadPrivacy();

    if (
      result
      && !this.destroyed
      && generation === this.auth.generation()
      && !this.privacyDirty()
    ) {
      this.privacyDraft.set({ ...result });
    }
  }

  updatePrivacyField(
    field: keyof SocialPrivacy,
    event: Event,
  ): void {
    const target = event.target;
    const draft = this.privacyDraft();

    if (
      !(target instanceof HTMLSelectElement)
      || !draft
      || this.privacySaving()
      || this.store.busy()
    ) {
      return;
    }

    const value = Number(target.value);

    if (
      value !== SocialAudience.Everyone
      && value !== SocialAudience.FriendsOnly
      && value !== SocialAudience.Nobody
    ) {
      return;
    }

    this.privacyDraft.set({
      ...draft,
      [field]: value,
    });

    this.privacyDirty.set(true);
    this.message.set('');
  }

  async discardPrivacyChanges(): Promise<void> {
    if (this.privacySaving() || this.store.busy()) {
      return;
    }

    this.privacyDirty.set(false);

    const current = this.store.privacy.data();

    if (current) {
      this.privacyDraft.set({ ...current });
    } else {
      this.privacyDraft.set(null);
    }

    await this.loadPrivacy();
  }

  async savePrivacy(): Promise<void> {
    const draft = this.privacyDraft();

    if (
      !draft
      || !this.privacyDirty()
      || this.privacySaving()
      || this.store.busy()
      || !this.auth.isAuthenticated()
    ) {
      return;
    }

    const generation = this.auth.generation();

    this.privacySaving.set(true);
    this.message.set('');

    try {
      const result = await this.store.updatePrivacy({
        ...draft,
      });

      if (
        this.destroyed
        || generation !== this.auth.generation()
      ) {
        return;
      }

      if (result === null) {
        this.message.set('webFriendPrivacyFailed');
        return;
      }

      this.privacyDirty.set(false);
      this.message.set('webFriendPrivacySaved');

      if (this.selectedUser()) {
        await this.refreshSelectedUser();
      }
    } finally {
      if (
        !this.destroyed
        && generation === this.auth.generation()
      ) {
        this.privacySaving.set(false);
      }
    }
  }

  presenceLabel(status: SocialPresenceStatus): string {
    switch (status) {
      case SocialPresenceStatus.Online:
        return 'webFriendOnline';

      case SocialPresenceStatus.InGame:
        return 'webFriendInGame';

      case SocialPresenceStatus.Offline:
        return 'webFriendOffline';

      case SocialPresenceStatus.Hidden:
        return 'webFriendHidden';

      default:
        return 'webFriendUnknown';
    }
  }

  openReport(): void {
    const user = this.selectedUser();

    if (
      !user
      || this.store.busy()
      || !this.auth.isAuthenticated()
    ) {
      return;
    }

    this.reportTarget.set({ ...user });
    this.reportReason.set(UserReportReason.Harassment);
    this.reportDescription.set('');
    this.message.set('');
  }

  closeReport(): void {
    if (this.reportSubmitting()) {
      return;
    }

    this.reportTarget.set(null);
    this.reportDescription.set('');
    this.reportReason.set(UserReportReason.Harassment);
  }

  updateReportReason(event: Event): void {
    const target = event.target;

    if (
      !(target instanceof HTMLSelectElement)
      || this.reportSubmitting()
    ) {
      return;
    }

    const value = Number(target.value);

    const reason = this.reportReasons.find(
      item => item.value === value,
    );

    if (reason) {
      this.reportReason.set(reason.value);
    }
  }

  updateReportDescription(event: Event): void {
    const target = event.target;

    if (
      target instanceof HTMLTextAreaElement
      && !this.reportSubmitting()
    ) {
      this.reportDescription.set(
        target.value.slice(0, this.reportMaximumLength),
      );
    }
  }

  async submitReport(event: Event): Promise<void> {
    event.preventDefault();

    const user = this.reportTarget();
    const description = this.reportDescription().trim();

    if (
      !user
      || !this.auth.isAuthenticated()
      || this.reportSubmitting()
      || this.store.busy()
      || description.length > this.reportMaximumLength
    ) {
      return;
    }

    if (
      this.reportReason() === UserReportReason.Other
      && !description
    ) {
      this.message.set('webFriendExplainReport');
      return;
    }

    const generation = this.auth.generation();

    this.reportSubmitting.set(true);
    this.message.set('');

    try {
      const result = await this.store.reportUser({
        target: this.target(user),
        reason: this.reportReason(),
        description: description || null,
      });

      if (
        this.destroyed
        || generation !== this.auth.generation()
      ) {
        return;
      }

      if (result === null) {
        this.message.set('webFriendReportFailed');
        return;
      }

      this.reportTarget.set(null);
      this.reportDescription.set('');
      this.reportReason.set(UserReportReason.Harassment);
      this.message.set('webFriendReportSent');
    } finally {
      if (
        !this.destroyed
        && generation === this.auth.generation()
      ) {
        this.reportSubmitting.set(false);
      }
    }
  }

  initials(username: string): string {
    return username.trim().slice(0, 2).toUpperCase();
  }

  async selectLeaderboardMode(
    mode: 'daily' | 'rush',
  ): Promise<void> {
    if (this.store.leaderboard.loading()) {
      return;
    }

    this.leaderboardMode.set(mode);

    await this.loadLeaderboard();
  }

  async selectLeaderboardPeriod(
    period: string,
  ): Promise<void> {
    if (
      this.store.leaderboard.loading()
      || !this.leaderboardPeriods.some(
        item => item.value === period,
      )
    ) {
      return;
    }

    this.leaderboardPeriod.set(period);

    await this.loadLeaderboard();
  }

  async selectLeaderboardDuration(
    duration: 180 | 300,
  ): Promise<void> {
    if (this.store.leaderboard.loading()) {
      return;
    }

    this.leaderboardDuration.set(duration);

    await this.loadLeaderboard();
  }

  async loadLeaderboard(): Promise<void> {
    if (
      this.destroyed
      || !this.auth.isAuthenticated()
      || this.store.leaderboard.loading()
    ) {
      return;
    }

    const request: FriendLeaderboardRequest = {
      mode: this.leaderboardMode(),
      period: this.leaderboardPeriod(),
      limit: 50,
    };

    if (this.leaderboardMode() === 'rush') {
      request.durationSeconds = this.leaderboardDuration();
    }

    this.store.leaderboard.reset();

    await this.store.loadLeaderboard(request);
  }

  private target(user: SocialUser): SocialTargetRequest {
    return {
      publicId: user.publicId,
      username: user.username,
    };
  }

  private async runAction(
    action: () => Promise<unknown>,
    successMessage: string,
  ): Promise<void> {
    if (
      this.destroyed
      || !this.auth.isAuthenticated()
      || this.store.busy()
    ) {
      return;
    }

    const generation = this.auth.generation();

    this.message.set('');

    const result = await action();

    if (
      this.destroyed
      || generation !== this.auth.generation()
    ) {
      return;
    }

    if (result === null) {
      this.message.set('webFriendOperationFailed');
      return;
    }

    this.message.set(successMessage);

    if (this.selectedUser()) {
      await this.refreshSelectedUser();
    }

    if (
      !this.destroyed
      && generation === this.auth.generation()
      && this.submittedQuery()
      && this.tab() === 'search'
    ) {
      await this.store.searchUsers({
        query: this.submittedQuery(),
        page: 1,
        pageSize: 20,
      });
    }
  }
}
