import { injectPresenceViewRefresh } from '../../core/services/presence-view-refresh';

import { MessageHistoryScroll } from './message-history-scroll';
import { getBattleInvitationId } from './messaging-dashboard-utils';
import { injectFeatureLocale } from '../../core/i18n/feature-locale-signal';
import { TranslocoPipe, TranslocoService } from '@jsverse/transloco';
import {
  ChangeDetectionStrategy,
  Component,
  computed,
  DestroyRef,
  ElementRef,
  viewChild,
  effect,
  untracked,
  inject,
  signal,
} from '@angular/core';

import { DatePipe } from '@angular/common';
import { toSignal } from '@angular/core/rxjs-interop';
import { Router } from '@angular/router';

import { BattleStore } from '../../core/services/battle-store';
import { BattleApi } from '../../core/services/battle-api';

import {
  BattleMatchType,
  BattleInvitationStatus,
} from '../../core/models/battle';

import type {
  BattleDuration,
  BattleInvitationDto,
} from '../../core/models/battle';
import { firstValueFrom } from 'rxjs';
import { FriendshipApi } from '../../core/services/friendship-api';
import { MessageType, MessageReportReason } from '../../core/models/messaging';
import { AuthSessionStore } from '../../core/services/auth-session-store';

import { MessagingStore } from '../../core/services/messaging-store';
import { MessagingRealtime } from '../../core/services/messaging-realtime';

import type {
  ConversationListItem,
  MessageResponse,
  MessageRequestItem,
} from '../../core/models/messaging';

import type { SocialUser } from '../../core/models/friendship';

type MessagingTab = 'conversations' | 'incoming' | 'outgoing';

@Component({
  selector: 'app-messaging-dashboard',
  standalone: true,
  imports: [TranslocoPipe, DatePipe, MessageHistoryScroll],
  templateUrl: './messaging-dashboard.html',
  styleUrl: './messaging-dashboard.scss',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class MessagingDashboard {
  readonly w117Locale = injectFeatureLocale();

  readonly store = inject(MessagingStore);
  private readonly transloco = inject(TranslocoService);
  private readonly activeLanguage = toSignal(
    this.transloco.langChanges$,
    { initialValue: this.transloco.getActiveLang() },
  );

  private translateUi(key: string): string {
    this.activeLanguage();
    return this.transloco.translate(key);
  }

  private readonly realtime = inject(MessagingRealtime);

  readonly tab = signal<MessagingTab>('conversations');
  readonly search = signal('');

  private readonly friendshipApi = inject(FriendshipApi);

  readonly newConversationOpen = signal(false);
  readonly userQuery = signal('');
  readonly submittedUserQuery = signal('');
  readonly userResults = signal<SocialUser[]>([]);
  readonly userSearchLoading = signal(false);
  readonly userSearchError = signal('');
  readonly userSearchPage = signal(0);
  readonly userSearchHasNext = signal(false);
  readonly openingConversation = signal(false);

  private userSearchRevision = 0;
  private openingRevision = 0;
  readonly composer = signal('');

  private readonly messageComposer =
    viewChild<ElementRef<HTMLTextAreaElement>>('messageComposer');

  private focusComposer(
    id: string | null,
    generation: number,
  ): void {
    requestAnimationFrame(() => {
      if (
        !id ||
        !this.contextCurrent(id, generation) ||
        this.tab() !== 'conversations' ||
        !this.chatVisible() ||
        this.selectedConversation() !== id
      ) {
        return;
      }

      const input = this.messageComposer()?.nativeElement;

      if (!input || input.disabled || !input.isConnected) {
        return;
      }

      const active = input.ownerDocument.activeElement;

      if (
        active &&
        active !== input &&
        active !== input.ownerDocument.body &&
        !active.closest('.message-composer') &&
        !active.closest('.pending-send')
      ) {
        return;
      }

      input.focus({ preventScroll: true });
    });
  }
  readonly mobileConversationOpen = signal(false);

  readonly selectedConversation = signal<string | null>(null);
  readonly sending = signal(false);
  readonly feedback = signal('');
  readonly editingId = signal<string | null>(null);
  readonly editDraft = signal('');
  readonly messageType = MessageType;

  private readonly battleStore = inject(BattleStore);
  private readonly battleApi = inject(BattleApi);
  private readonly router = inject(Router);

  readonly battleInvitationOpen = signal(false);
  readonly battleInvitationBusy = signal(false);
  readonly battleInvitationFeedback = signal('');
  readonly battleInvitationDuration = signal<BattleDuration>(180);
  readonly battleInvitationType = signal<BattleMatchType>(
    BattleMatchType.Friendly,
  );

  readonly battleInvitationTypes = BattleMatchType;
  readonly battleInvitationStatuses = BattleInvitationStatus;

  readonly battleInvitationStates = signal<
    Record<string, BattleInvitationDto>
  >({});

  readonly battleInvitationLocked = computed(() =>
    this.battleInvitationBusy()
    || this.store.busy()
    || this.sending()
    || !!this.store.pendingSend()
    || this.openingConversation(),
  );

  private battleInvitationRevision = 0;

  readonly receipts = this.store.receipts.data;
  readonly typingStatus = this.store.typing.data;

  private readonly auth = inject(AuthSessionStore);
  private readonly destroyRef = inject(DestroyRef);

  private typingTimer: ReturnType<typeof setTimeout> | null = null;
  private typingConversation: string | null = null;
  private typingGeneration = -1;
  private typingSentAt = 0;
  private receiptRunning = false;
  private receiptRevision = 0;
  private receiptPending: {
    id: string;
    generation: number;
    sequence: number;
  } | null = null;

  private readonly documentVisible = signal(
    document.visibilityState === 'visible',
  );

  private readonly mobileViewport = signal(
    window.matchMedia('(max-width: 760px)').matches,
  );

  private readonly chatVisible = computed(() =>
    this.documentVisible()
    && this.tab() === 'conversations'
    && (
      !this.mobileViewport()
      || this.mobileConversationOpen()
    ),
  );

  private resetReceiptQueue(): void {
    this.receiptRevision++;
    this.receiptPending = null;
    this.receiptRunning = false;
  }
  private destroyed = false;

  private contextCurrent(id: string | null, generation: number): boolean {
    return !this.destroyed &&
      this.auth.isAuthenticated() &&
      this.auth.generation() === generation &&
      this.store.activeConversationId() === id;
  }

  readonly conversations = this.store.conversationItems;

  readonly activeConversation = computed(() => {
    const id = this.store.activeConversationId();

    return this.conversations().find(
      item => item.conversationId === id,
    ) ?? null;
  });
  readonly messages = this.store.messages;

  readonly incomingRequests = () =>
    this.store.incomingRequests.data()?.items ?? [];

  readonly outgoingRequests = () =>
    this.store.outgoingRequests.data()?.items ?? [];

  readonly filteredConversations = () => {
    const query = this.search().trim().toLocaleLowerCase('tr-TR');

    if (!query) {
      return this.conversations();
    }

    return this.conversations().filter(item =>
      (item.otherUser?.username ?? '')
        .toLocaleLowerCase('tr-TR')
        .includes(query)
    );
  };

  readonly onlinePresence = injectPresenceViewRefresh(
    () => {
      const targets = this.conversations().flatMap(item =>
        item.otherUser
          ? [{
              publicId: item.otherUser.publicId,
              username: item.otherUser.username,
            }]
          : [],
      );

      const activeUser = this.activeConversation()?.otherUser;

      if (activeUser) {
        targets.unshift({
          publicId: activeUser.publicId,
          username: activeUser.username,
        });
      }

      return targets;
    },
    () => this.tab() === 'conversations',
  );

  constructor() {
    void this.realtime;

    effect(() => {
      const generation = this.auth.generation();
      const conversationId = this.store.activeConversationId();

      untracked(() => {
        void generation;
        void conversationId;

        this.battleInvitationRevision++;
        this.battleInvitationOpen.set(false);
        this.battleInvitationBusy.set(false);
        this.battleInvitationFeedback.set('');
        this.battleInvitationStates.set({});
      });
    });

    effect(() => {
      const generation = this.auth.generation();
      const authenticated = this.auth.isAuthenticated();

      untracked(() => {
        this.stopTyping();
        this.resetReceiptQueue();
        this.composer.set('');
        this.search.set('');
        this.resetUserSearch();
        this.openingRevision++;
        this.openingConversation.set(false);
        this.newConversationOpen.set(false);
        this.sending.set(false);
        this.feedback.set('');
        this.cancelEditing();
        this.selectedConversation.set(null);
        this.mobileConversationOpen.set(false);
        this.tab.set('conversations');

        if (authenticated && generation === this.auth.generation()) {
          void this.initialize();
        }
      });
    });

    effect(() => {
      const id = this.store.activeConversationId();
      const messages = this.messages();
      const receipts = this.receipts();
      const generation = this.auth.generation();
      const authenticated = this.auth.isAuthenticated();
      const busy = this.store.busy();
      const visible = this.chatVisible();

      if (
        !id
        || !authenticated
        || busy
        || !visible
        || !receipts
        || receipts.conversationId !== id
        || this.selectedConversation() !== id
      ) {
        return;
      }

      const highest = messages.reduce(
        (value, message) =>
          message.isMine ? value : Math.max(value, message.sequence),
        0,
      );

      if (highest > receipts.lastReadSequence) {
        untracked(() => {
          void this.acknowledgeMessages(id, generation, highest);
        });
      }
    });

    const media = window.matchMedia('(max-width: 760px)');

    const onViewport = () => {
      this.mobileViewport.set(media.matches);

      if (this.chatVisible()) {
        void this.refreshConversation();
      } else {
        this.stopTyping();
        this.receiptPending = null;
      }
    };

    const onVisibility = () => {
      this.documentVisible.set(
        document.visibilityState === 'visible',
      );

      if (this.chatVisible()) {
        void this.refreshConversation();
      } else {
        this.stopTyping();
        this.receiptPending = null;
      }
    };

    media.addEventListener('change', onViewport);
    document.addEventListener('visibilitychange', onVisibility);

    this.destroyRef.onDestroy(() => {
      this.stopTyping();
      this.destroyed = true;
      this.userSearchRevision++;
      this.openingRevision++;
      this.resetReceiptQueue();
      media.removeEventListener('change', onViewport);
      document.removeEventListener('visibilitychange', onVisibility);
    });
  }

  private async initialize(): Promise<void> {
    await Promise.all([
      this.store.loadConversations(),
      this.store.loadUnread(),
      this.store.loadIncomingRequests(),
      this.store.loadOutgoingRequests(),
    ]);
  }

  async selectConversation(item: ConversationListItem): Promise<void> {
    if (
      this.openingConversation() ||
      this.store.busy() ||
      this.store.pendingSend()
    ) {
      return;
    }

    this.stopTyping();
    this.resetReceiptQueue();
    this.cancelEditing();
    this.composer.set('');
    this.feedback.set('');
    this.selectedConversation.set(null);

    const generation = this.auth.generation();

    await this.store.selectConversation(item.conversationId);

    if (
      !this.contextCurrent(item.conversationId, generation)
      || !this.store.conversation.data()
    ) {
      return;
    }

    this.selectedConversation.set(item.conversationId);
    this.mobileConversationOpen.set(true);

    await this.refreshConversation();
  }

  private resetUserSearch(): void {
    this.userSearchRevision++;
    this.userQuery.set('');
    this.submittedUserQuery.set('');
    this.userResults.set([]);
    this.userSearchLoading.set(false);
    this.userSearchError.set('');
    this.userSearchPage.set(0);
    this.userSearchHasNext.set(false);
  }

  toggleNewConversation(): void {
    if (this.openingConversation()) {
      return;
    }

    const open = !this.newConversationOpen();

    this.resetUserSearch();
    this.newConversationOpen.set(open);
  }

  onUserQueryInput(event: Event): void {
    if (!(event.target instanceof HTMLInputElement)) {
      return;
    }

    this.userSearchRevision++;
    this.userQuery.set(event.target.value);
    this.submittedUserQuery.set('');
    this.userResults.set([]);
    this.userSearchPage.set(0);
    this.userSearchHasNext.set(false);
    this.userSearchLoading.set(false);
    this.userSearchError.set('');
  }

  async searchUsers(loadMore = false): Promise<void> {
    if (
      !this.auth.isAuthenticated() ||
      !this.newConversationOpen() ||
      this.userSearchLoading() ||
      this.openingConversation()
    ) {
      return;
    }

    const query = this.userQuery().trim();

    if (query.length < 2 || query.length > 100) {
      this.userSearchError.set(
        'webMsgSearchLength',
      );
      return;
    }

    if (
      loadMore &&
      (
        !this.userSearchHasNext() ||
        query !== this.submittedUserQuery()
      )
    ) {
      return;
    }

    const page = loadMore ? this.userSearchPage() + 1 : 1;
    const generation = this.auth.generation();
    const revision = ++this.userSearchRevision;

    const current = () =>
      !this.destroyed &&
      this.auth.isAuthenticated() &&
      this.auth.generation() === generation &&
      this.userSearchRevision === revision &&
      this.newConversationOpen();

    if (!loadMore) {
      this.userResults.set([]);
      this.userSearchPage.set(0);
      this.userSearchHasNext.set(false);
    }

    this.submittedUserQuery.set(query);
    this.userSearchError.set('');
    this.userSearchLoading.set(true);

    try {
      const result = await firstValueFrom(
        this.friendshipApi.searchUsers({
          query,
          page,
          pageSize: 20,
        }),
      );

      if (!current()) {
        return;
      }

      if (result.page !== page) {
        throw new Error('Invalid search page');
      }

      const users = new Map<string, SocialUser>();

      if (loadMore) {
        for (const user of this.userResults()) {
          users.set(user.publicId, user);
        }
      }

      for (const user of result.items) {
        users.set(user.publicId, user);
      }

      this.userResults.set([...users.values()]);
      this.userSearchPage.set(page);
      this.userSearchHasNext.set(result.hasNextPage);
    } catch {
      if (current()) {
        this.userSearchError.set(
          'webMsgUsersFailed',
        );
      }
    } finally {
      if (current()) {
        this.userSearchLoading.set(false);
      }
    }
  }

  async startConversation(user: SocialUser): Promise<void> {
    if (
      !this.auth.isAuthenticated() ||
      this.openingConversation() ||
      this.store.busy() ||
      this.store.pendingSend()
    ) {
      return;
    }

    this.stopTyping();
    this.resetReceiptQueue();
    this.cancelEditing();

    const generation = this.auth.generation();
    const revision = ++this.openingRevision;

    const current = () =>
      !this.destroyed &&
      this.auth.isAuthenticated() &&
      this.auth.generation() === generation &&
      this.openingRevision === revision;

    this.openingConversation.set(true);
    this.userSearchError.set('');

    try {
      const result = await this.store.openConversation({
        username: user.username,
        publicId: user.publicId,
      });

      if (!current()) {
        return;
      }

      if (
        !result ||
        this.store.activeConversationId() !== result.conversationId
      ) {
        this.userSearchError.set(
          'webMsgOpenPrivacyFailed',
        );
        return;
      }

      this.composer.set('');
      this.feedback.set('');
      this.selectedConversation.set(result.conversationId);
      this.mobileConversationOpen.set(true);
      this.tab.set('conversations');

      this.resetUserSearch();
      this.newConversationOpen.set(false);

      await Promise.all([
        this.store.loadConversations(),
        this.store.loadUnread(),
        this.refreshConversation(),
      ]);
    } catch {
      if (current()) {
        this.userSearchError.set('webMsgOpenFailed');
      }
    } finally {
      if (current()) {
        this.openingConversation.set(false);
      }
    }
  }
  readonly requestListLoading = computed(() =>
    this.tab() === 'incoming'
      ? this.store.incomingRequests.loading()
      : this.store.outgoingRequests.loading(),
  );

  readonly requestListHasMore = computed(() =>
    this.tab() === 'incoming'
      ? this.store.hasMoreIncomingRequests()
      : this.store.hasMoreOutgoingRequests(),
  );

  readonly requestListError = computed(() =>
    this.tab() === 'incoming'
      ? this.store.incomingRequests.error()
      : this.store.outgoingRequests.error(),
  );

  async loadMoreConversations(): Promise<void> {
    if (
      this.store.conversations.loading()
      || !this.store.hasMoreConversations()
    ) {
      return;
    }

    await this.store.loadMoreConversations();
  }

  async loadMoreRequests(): Promise<void> {
    if (this.requestListLoading() || !this.requestListHasMore()) {
      return;
    }

    if (this.tab() === 'incoming') {
      await this.store.loadMoreIncomingRequests();
    } else if (this.tab() === 'outgoing') {
      await this.store.loadMoreOutgoingRequests();
    }
  }

  async retryRequestList(): Promise<void> {
    if (this.requestListLoading()) {
      return;
    }

    if (this.tab() === 'incoming') {
      await this.store.loadIncomingRequests();
    } else if (this.tab() === 'outgoing') {
      await this.store.loadOutgoingRequests();
    }
  }

  async loadMoreHistory(): Promise<void> {
    await this.store.loadHistory();
  }

  toggleMessageMenu(trigger: HTMLElement, menu: HTMLElement): void {
    if (!menu.togglePopover({ source: trigger })) return;
    const anchor = trigger.getBoundingClientRect();
    const { width, height } = menu.getBoundingClientRect();
    const left = Math.min(anchor.right - width, window.innerWidth - width - 8);
    const top = anchor.bottom + 4 + height <= window.innerHeight - 8
      ? anchor.bottom + 4 : anchor.top - height - 4;
    menu.style.left = Math.max(8, left) + 'px';
    menu.style.top = Math.max(8, top) + 'px';
    menu.querySelector<HTMLButtonElement>('button:enabled')?.focus({ preventScroll: true });
  }

  async sendMessage(): Promise<void> {
    const content = this.composer().trim();

    if (
      !content ||
      content.length > 1000 ||
      !this.store.canSend() ||
      this.sending()
    ) {
      return;
    }

    this.stopTyping();

    const id = this.store.activeConversationId();
    const generation = this.auth.generation();

    this.messageComposer()?.nativeElement.focus({ preventScroll: true });
    this.sending.set(true);
    const draft = this.composer();
    this.composer.set('');

    try {
      const result = await this.store.sendMessage(content);

      if (!result && this.contextCurrent(id, generation) && !this.composer()) {
        this.composer.set(draft);
      }
      if (result && this.contextCurrent(id, generation)) {
        this.feedback.set('');
        void this.store.loadReceipts();
        this.focusComposer(id, generation);
      }
    } finally {
      if (
        !this.destroyed
        && this.auth.generation() === generation
      ) {
        this.sending.set(false);
      }
    }
  }

  async retryMessage(): Promise<void> {
    const id = this.store.activeConversationId();
    const generation = this.auth.generation();

    const pending = this.store.pendingSend();
    const result = await this.store.retryPendingSend();

    if (result && this.contextCurrent(id, generation)) {
      if (this.composer().trim() === pending?.request.content) this.composer.set('');
      this.feedback.set('');
      void this.store.loadReceipts();
      this.focusComposer(id, generation);
    }
  }

  onComposerEnter(event: Event): void {
    const keyboardEvent = event as KeyboardEvent;
    if (keyboardEvent.shiftKey || keyboardEvent.isComposing) {
      return;
    }

    event.preventDefault();
    void this.sendMessage();
  }

  async changeTab(tab: MessagingTab): Promise<void> {
    if (this.openingConversation()) {
      return;
    }

    this.stopTyping();
    this.cancelEditing();

    if (tab !== 'conversations') {
      this.receiptPending = null;
    }

    this.tab.set(tab);

    if (tab === 'conversations') {
      void this.refreshConversation();
    }

    if (tab === 'incoming') {
      await this.store.loadIncomingRequests();
    }

    if (tab === 'outgoing') {
      await this.store.loadOutgoingRequests();
    }
  }

  async acceptRequest(request: MessageRequestItem): Promise<void> {
    await this.store.acceptRequest(request.requestId);
  }

  async rejectRequest(request: MessageRequestItem): Promise<void> {
    await this.store.rejectRequest(request.requestId);
  }

  async cancelRequest(request: MessageRequestItem): Promise<void> {
    await this.store.cancelRequest(request.requestId);
  }

  async refreshConversation(): Promise<void> {
    const id = this.store.activeConversationId();
    const generation = this.auth.generation();

    if (
      !id
      || !this.contextCurrent(id, generation)
      || !this.chatVisible()
      || this.selectedConversation() !== id
    ) {
      return;
    }

    await Promise.all([
      this.store.loadReceipts(),
      this.store.loadTyping(),
    ]);

    if (!this.contextCurrent(id, generation)) {
      return;
    }

    const highest = this.messages().reduce(
      (value, message) =>
        message.isMine ? value : Math.max(value, message.sequence),
      0,
    );

    await this.acknowledgeMessages(id, generation, highest);
  }

  private canAcknowledge(
    id: string,
    generation: number,
  ): boolean {
    return this.contextCurrent(id, generation)
      && this.chatVisible()
      && this.selectedConversation() === id
      && this.receipts()?.conversationId === id;
  }

  private async acknowledgeMessages(
    id: string,
    generation: number,
    sequence: number,
  ): Promise<void> {
    if (
      sequence <= 0
      || !Number.isSafeInteger(sequence)
      || !this.canAcknowledge(id, generation)
    ) {
      return;
    }

    const pending = this.receiptPending;

    this.receiptPending = {
      id,
      generation,
      sequence:
        pending?.id === id
        && pending.generation === generation
          ? Math.max(sequence, pending.sequence)
          : sequence,
    };

    if (this.receiptRunning) {
      return;
    }

    this.receiptRunning = true;

    const revision = this.receiptRevision;

    const current = () =>
      !this.destroyed
      && revision === this.receiptRevision;

    try {
      while (current() && this.receiptPending) {
        const work = this.receiptPending;
        this.receiptPending = null;

        if (!this.canAcknowledge(work.id, work.generation)) {
          continue;
        }

        const receipt = this.receipts();

        if (!receipt) {
          continue;
        }

        const target = Math.min(
          work.sequence,
          receipt.lastMessageSequence,
        );

        if (target <= 0) {
          continue;
        }

        if (target > receipt.lastDeliveredSequence) {
          await this.store.markDelivered(target);
        }

        if (!current()) {
          return;
        }

        if (!this.canAcknowledge(work.id, work.generation)) {
          continue;
        }

        const updated = this.receipts();

        if (
          updated
          && updated.lastDeliveredSequence >= target
          && updated.lastReadSequence < target
        ) {
          await this.store.markRead(target);
        }
      }
    } finally {
      if (current()) {
        this.receiptRunning = false;
      }
    }
  }

  receiptLabel(message: MessageResponse): string {
    const receipt = this.receipts();

    if (!message.isMine) {
      return '';
    }

    if (receipt && message.sequence <= receipt.otherLastReadSequence) {
      return 'webMsgRead';
    }

    if (receipt && message.sequence <= receipt.otherLastDeliveredSequence) {
      return 'webMsgDelivered';
    }

    return 'webMsgSent';
  }

  onComposerInput(event: Event): void {
    if (!(event.target instanceof HTMLTextAreaElement)) {
      return;
    }

    this.composer.set(event.target.value);

    const id = this.store.activeConversationId();
    const generation = this.auth.generation();

    if (
      !id ||
      !this.composer().trim() ||
      !this.store.canSend()
    ) {
      this.stopTyping();
      return;
    }

    if (
      this.typingConversation !== id ||
      this.typingGeneration !== generation
    ) {
      this.stopTyping();
    }

    this.typingConversation = id;
    this.typingGeneration = generation;

    if (Date.now() - this.typingSentAt >= 2500) {
      this.typingSentAt = Date.now();
      void this.store.updateTyping(true);
    }

    if (this.typingTimer !== null) {
      clearTimeout(this.typingTimer);
    }

    this.typingTimer = setTimeout(() => this.stopTyping(), 1800);
  }

  stopTyping(): void {
    if (this.typingTimer !== null) {
      clearTimeout(this.typingTimer);
      this.typingTimer = null;
    }

    const id = this.typingConversation;
    const generation = this.typingGeneration;

    this.typingConversation = null;
    this.typingGeneration = -1;
    this.typingSentAt = 0;

    if (id && this.contextCurrent(id, generation)) {
      void this.store.updateTyping(false);
    }
  }

  canEdit(message: MessageResponse): boolean {
    return message.isMine &&
      message.type === MessageType.Text &&
      !message.deletedForEveryoneAtUtc &&
      message.content !== null;
  }

  startEditing(message: MessageResponse): void {
    if (!this.canEdit(message) || this.store.busy()) {
      return;
    }

    this.editingId.set(message.messageId);
    this.editDraft.set(message.content ?? '');
  }

  cancelEditing(): void {
    this.editingId.set(null);
    this.editDraft.set('');
  }

  async saveEdit(message: MessageResponse): Promise<void> {
    const content = this.editDraft().trim();
    const id = this.store.activeConversationId();
    const generation = this.auth.generation();

    if (
      !this.canEdit(message) ||
      !content ||
      content.length > 1000 ||
      this.store.busy()
    ) {
      return;
    }

    const result = await this.store.editMessage(message.messageId, content);

    if (!this.contextCurrent(id, generation)) {
      return;
    }

    this.feedback.set(result ? 'webMsgUpdated' : 'webMsgUpdateFailed');

    if (result) {
      this.cancelEditing();
    }
  }

  async removeMessage(
    message: MessageResponse,
    everyone: boolean,
  ): Promise<void> {
    if (this.store.busy() || this.store.pendingSend()) {
      return;
    }

    if (everyone && (!message.isMine || message.deletedForEveryoneAtUtc)) {
      return;
    }

    if (!window.confirm(
      everyone ? this.transloco.translate('webMsgConfirmDeleteEveryone') : this.transloco.translate('webMsgConfirmDeleteSelf'),
    )) {
      return;
    }

    const id = this.store.activeConversationId();
    const generation = this.auth.generation();

    const result = everyone
      ? await this.store.deleteForEveryone(message.messageId)
      : await this.store.deleteForSelf(message.messageId);

    if (this.contextCurrent(id, generation)) {
      this.feedback.set(result ? 'webMsgDeleteSuccess' : 'webMsgDeleteFailed');
      this.cancelEditing();
    }
  }

  async reportMessage(message: MessageResponse): Promise<void> {
    if (
      message.isMine
      || message.deletedForEveryoneAtUtc
      || this.store.busy()
      || this.store.pendingSend()
    ) {
      return;
    }

    const id = this.store.activeConversationId();
    const generation = this.auth.generation();

    if (!id || message.conversationId !== id) {
      return;
    }

    const reasons = new Map<string, MessageReportReason>([
      ['1', MessageReportReason.Harassment],
      ['2', MessageReportReason.Spam],
      ['3', MessageReportReason.InappropriateContent],
      ['4', MessageReportReason.Threat],
      ['5', MessageReportReason.Other],
    ]);

    const selection = window.prompt(
      [
        this.transloco.translate('webMsgReportSelect'),
        this.transloco.translate('webMsgReportHarassment'),
        this.transloco.translate('webMsgReportSpam'),
        this.transloco.translate('webMsgReportInappropriate'),
        this.transloco.translate('webMsgReportThreat'),
        this.transloco.translate('webMsgReportOther'),
      ].join('\n'),
      '1',
    );

    if (selection === null) {
      return;
    }

    const reason = reasons.get(selection.trim());

    if (reason === undefined) {
      this.feedback.set('webMsgReportInvalid');
      return;
    }

    const description = window.prompt(
      reason === MessageReportReason.Other
        ? this.transloco.translate('webMsgReportRequired')
        : this.transloco.translate('webMsgReportOptional'),
      '',
    );

    if (description === null) {
      return;
    }

    const normalized = description.trim();

    if (
      reason === MessageReportReason.Other
      && !normalized
    ) {
      this.feedback.set('webMsgReportOtherRequired');
      return;
    }

    if (normalized.length > 500) {
      this.feedback.set(
        'webMsgReportLength',
      );
      return;
    }

    if (
      !this.contextCurrent(id, generation)
      || this.store.busy()
      || this.store.pendingSend()
    ) {
      return;
    }

    if (!window.confirm(this.transloco.translate('webMsgConfirmReport'))) {
      return;
    }

    const result = await this.store.reportMessage(message.messageId, {
      reason,
      description: normalized || null,
    });

    if (this.contextCurrent(id, generation)) {
      this.feedback.set(
        result
          ? 'webMsgReportSent'
          : 'webMsgReportFailed',
      );
    }
  }

  async toggleMute(): Promise<void> {
    const conversation = this.activeConversation();

    if (!conversation || this.store.busy()) {
      return;
    }

    const id = conversation.conversationId;
    const generation = this.auth.generation();

    const result = await this.store.updateMute({
      isMuted: !conversation.isMuted,
    });

    if (this.contextCurrent(id, generation)) {
      this.feedback.set(result ? 'webMsgMuteUpdated' : 'webMsgOperationFailed');
      void this.store.loadConversations();
    }
  }

  async clearChat(): Promise<void> {
    if (
      this.store.busy() ||
      this.store.pendingSend() ||
      !window.confirm(this.transloco.translate('webMsgConfirmClear'))
    ) {
      return;
    }

    const id = this.store.activeConversationId();
    const generation = this.auth.generation();

    const result = await this.store.clearConversation();

    if (this.contextCurrent(id, generation)) {
      this.cancelEditing();
      this.feedback.set(result ? 'webMsgCleared' : 'webMsgOperationFailed');
    }
  }

  toggleBattleInvitation(): void {
    if (
      this.battleInvitationLocked()
      || !this.activeConversation()?.otherUser
    ) {
      return;
    }

    this.battleInvitationFeedback.set('');
    this.battleInvitationOpen.update(value => !value);
  }

  selectBattleDuration(duration: BattleDuration): void {
    if (
      !this.battleInvitationLocked()
      && (duration === 180 || duration === 300)
    ) {
      this.battleInvitationDuration.set(duration);
    }
  }

  selectBattleType(type: BattleMatchType): void {
    if (
      !this.battleInvitationLocked()
      && (
        type === BattleMatchType.Friendly
        || type === BattleMatchType.RankedFriendly
      )
    ) {
      this.battleInvitationType.set(type);
    }
  }

  private battleInvitationContextCurrent(
    conversationId: string,
    generation: number,
    revision: number,
  ): boolean {
    return this.contextCurrent(conversationId, generation)
      && this.battleInvitationRevision === revision;
  }

  battleInvitationId(message: MessageResponse): string | null {
    return getBattleInvitationId(message);
  }

  battleInvitationState(
    message: MessageResponse,
  ): BattleInvitationDto | null {
    const id = this.battleInvitationId(message);

    return id
      ? this.battleInvitationStates()[id] ?? null
      : null;
  }

  battleInvitationLabel(message: MessageResponse): string {
    const invitation = this.battleInvitationState(message);

    if (!invitation) {
      return 'webMsgInviteCheck';
    }

    if (
      invitation.status === BattleInvitationStatus.Pending
      && Date.parse(invitation.expiresAtUtc) <= Date.now()
    ) {
      return 'webMsgInviteExpired';
    }

    switch (invitation.status) {
      case BattleInvitationStatus.Pending:
        return 'webMsgInvitePending';

      case BattleInvitationStatus.Accepted:
        return 'webMsgInviteAccepted';

      case BattleInvitationStatus.Rejected:
        return 'webMsgInviteRejected';

      default:
        return 'webMsgInviteInactive';
    }
  }

  canRespondToBattleInvitation(
    message: MessageResponse,
  ): boolean {
    const invitation = this.battleInvitationState(message);

    return !this.battleInvitationLocked()
      && !!invitation
      && invitation.status === BattleInvitationStatus.Pending
      && invitation.conversationId === message.conversationId
      && Date.parse(invitation.expiresAtUtc) > Date.now()
      && invitation.senderPublicId
        === this.activeConversation()?.otherUser?.publicId;
  }

  private saveBattleInvitation(
    invitation: BattleInvitationDto,
  ): void {
    this.battleInvitationStates.update(previous => ({
      ...previous,
      [invitation.invitationId]: invitation,
    }));
  }

  async sendBattleInvitation(): Promise<void> {
    const conversation = this.activeConversation();
    const target = conversation?.otherUser;

    if (
      this.battleInvitationLocked()
      || !conversation
      || !target
      || conversation.conversationId
        !== this.store.activeConversationId()
    ) {
      return;
    }

    const id = conversation.conversationId;
    const generation = this.auth.generation();
    const revision = this.battleInvitationRevision;

    const current = () =>
      this.battleInvitationContextCurrent(
        id,
        generation,
        revision,
      );

    this.battleInvitationBusy.set(true);
    this.battleInvitationFeedback.set('');

    try {
      const result = await this.battleStore.sendInvitation({
        target: {
          username: target.username,
          publicId: target.publicId,
        },
        invitation: {
          username: target.username,
          publicId: target.publicId,
          conversationId: id,
          durationSeconds: this.battleInvitationDuration(),
          matchType: this.battleInvitationType(),
        },
      });

      if (!current()) {
        return;
      }

      if (!result) {
        this.battleInvitationFeedback.set(
          'webMsgInviteSendFailed',
        );
        return;
      }

      this.battleInvitationOpen.set(false);

      this.battleInvitationFeedback.set(
        'webMsgInviteSent',
      );

      await this.store.synchronizeAllMessages();
    } catch {
      if (current()) {
        this.battleInvitationFeedback.set(
          'webMsgInviteUnconfirmed',
        );
      }
    } finally {
      if (current()) {
        this.battleInvitationBusy.set(false);
      }
    }
  }

  async refreshBattleInvitation(
    message: MessageResponse,
  ): Promise<void> {
    const invitationId = this.battleInvitationId(message);
    const conversationId = this.store.activeConversationId();

    if (
      !invitationId
      || !conversationId
      || message.conversationId !== conversationId
      || this.battleInvitationLocked()
    ) {
      return;
    }

    const generation = this.auth.generation();
    const revision = this.battleInvitationRevision;

    const current = () =>
      this.battleInvitationContextCurrent(
        conversationId,
        generation,
        revision,
      );

    this.battleInvitationBusy.set(true);
    this.battleInvitationFeedback.set('');

    try {
      const result = await firstValueFrom(
        this.battleApi.getInvitation(invitationId),
      );

      if (!current()) {
        return;
      }

      if (
        result.invitationId !== invitationId
        || result.conversationId !== conversationId
      ) {
        throw new Error('INVALID_BATTLE_INVITATION');
      }

      this.saveBattleInvitation(result);
    } catch {
      if (current()) {
        this.battleInvitationFeedback.set(
          'webMsgInviteStatusFailed',
        );
      }
    } finally {
      if (current()) {
        this.battleInvitationBusy.set(false);
      }
    }
  }

  async acceptBattleInvitation(
    message: MessageResponse,
  ): Promise<void> {
    await this.respondToBattleInvitation(message, true);
  }

  async rejectBattleInvitation(
    message: MessageResponse,
  ): Promise<void> {
    await this.respondToBattleInvitation(message, false);
  }

  private async respondToBattleInvitation(
    message: MessageResponse,
    accept: boolean,
  ): Promise<void> {
    const invitationId = this.battleInvitationId(message);
    const conversationId = this.store.activeConversationId();

    if (
      !invitationId
      || !conversationId
      || message.conversationId !== conversationId
      || !this.canRespondToBattleInvitation(message)
    ) {
      return;
    }

    const generation = this.auth.generation();
    const revision = this.battleInvitationRevision;

    const current = () =>
      this.battleInvitationContextCurrent(
        conversationId,
        generation,
        revision,
      );

    this.battleInvitationBusy.set(true);
    this.battleInvitationFeedback.set('');

    try {
      // Mesajdaki eski davet bilgisine güvenme.
      // İşlemden hemen önce sunucudaki durumu doğrula.
      const invitation = await firstValueFrom(
        this.battleApi.getInvitation(invitationId),
      );

      if (!current()) {
        return;
      }

      if (
        invitation.invitationId !== invitationId
        || invitation.conversationId !== conversationId
      ) {
        throw new Error('INVALID_BATTLE_INVITATION');
      }

      this.saveBattleInvitation(invitation);

      if (
        invitation.status !== BattleInvitationStatus.Pending
        || Date.parse(invitation.expiresAtUtc) <= Date.now()
        || invitation.senderPublicId
          !== this.activeConversation()?.otherUser?.publicId
      ) {
        this.battleInvitationFeedback.set(
          'webMsgInviteUnavailable',
        );
        return;
      }

      const result = accept
        ? await this.battleStore.acceptInvitation(invitationId)
        : await this.battleStore.rejectInvitation(invitationId);

      if (!current()) {
        return;
      }

      if (!result) {
        this.battleInvitationFeedback.set(
          'webMsgInviteActionFailed',
        );
        return;
      }

      // Son durumu sunucudan tekrar al.
      const updated = await firstValueFrom(
        this.battleApi.getInvitation(invitationId),
      );

      if (!current()) {
        return;
      }

      if (
        updated.invitationId !== invitationId
        || updated.conversationId !== conversationId
      ) {
        throw new Error('INVALID_BATTLE_INVITATION');
      }

      this.saveBattleInvitation(updated);

      this.battleInvitationFeedback.set(
        accept ? 'webMsgInviteAcceptedFeedback' : 'webMsgInviteRejectedFeedback',
      );

      if (
        accept
        && updated.status === BattleInvitationStatus.Accepted
        && updated.matchId
      ) {
        this.stopTyping();

        await this.router.navigate(['/battle']);
      }
    } catch {
      if (current()) {
        this.battleInvitationFeedback.set(
          'webMsgInviteResultUnconfirmed',
        );
      }
    } finally {
      if (current()) {
        this.battleInvitationBusy.set(false);
      }
    }
  }

  async openAcceptedBattle(
    message: MessageResponse,
  ): Promise<void> {
    const invitation = this.battleInvitationState(message);

    if (
      this.battleInvitationLocked()
      || !invitation
      || invitation.status !== BattleInvitationStatus.Accepted
      || !invitation.matchId
      || invitation.conversationId
        !== this.store.activeConversationId()
    ) {
      return;
    }

    this.stopTyping();
    await this.router.navigate(['/battle']);
  }

  messageText(message: MessageResponse): string {
    if (message.type === MessageType.BattleInvite) {
      return this.translateUi('webMsgBattleInvite');
    }

    if (message.type === MessageType.BattleResult) {
      return this.translateUi('webMsgBattleResult');
    }

    return message.content ?? '';
  }

  closeMobileConversation(): void {
    if (
      this.store.busy()
      || this.store.pendingSend()
      || this.sending()
      || this.openingConversation()
    ) {
      this.feedback.set(
        'webMsgWaitOperation',
      );
      return;
    }

    this.stopTyping();

    if (!this.store.closeConversation()) {
      return;
    }

    this.resetReceiptQueue();
    this.cancelEditing();
    this.composer.set('');
    this.feedback.set('');
    this.selectedConversation.set(null);
    this.mobileConversationOpen.set(false);
  }

  trackConversation(
    _index: number,
    item: ConversationListItem,
  ): string {
    return item.conversationId;
  }

  trackMessage(
    _index: number,
    item: MessageResponse,
  ): string {
    return item.messageId;
  }

  trackRequest(
    _index: number,
    item: MessageRequestItem,
  ): string {
    return item.requestId;
  }

  getUserName(user: SocialUser | null): string {
    return user?.username ?? this.translateUi('webMsgUnknownUser');
  }
}
