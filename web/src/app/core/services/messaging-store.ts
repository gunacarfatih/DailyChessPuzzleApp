import { createOperationId } from './operation-id';
import {
  computed,
  effect,
  inject,
  Injectable,
  signal,
  untracked,
} from '@angular/core';

import {
  firstValueFrom,
  map,
  Observable,
  expand,
  reduce,
  EMPTY,
} from 'rxjs';

import { AuthSessionStore } from './auth-session-store';
import { MessagingOutbox } from './messaging-outbox';
import { MessagingApi } from './messaging-api';
import { FeatureStoreScope } from './feature-store-scope';
import { FeatureResource } from './feature-resource';
import { SocialActionResource } from './social-action-resource';

import { ApiError } from '../models/api-error';
import { isGuid } from '../models/feature-validation';

import type { SocialTargetRequest } from '../models/friendship';

import type {
  ConversationListResponse,
  ConversationResponse,
  ConversationReceiptResponse,
  MessageHistoryResponse,
  MessageRequestListResponse,
  MessageResponse,
  MessageSyncResponse,
  ReportMessageRequest,
  SendMessageRequest,
  TypingStatusResponse,
  UnreadMessagesResponse,
  UpdateConversationMuteRequest,
} from '../models/messaging';

interface MessagingPage<T> {
  page: number;
  pageSize: number;
  hasNextPage: boolean;
  items: T[];
}

interface PendingSend {
  readonly conversationId: string;
  readonly request: SendMessageRequest;
  readonly createdAtUtc?: string;
}

interface ConversationState {
  readonly generation: number;
  readonly revision: number;
  readonly conversationId: string | null;
  readonly messages: readonly MessageResponse[];
  readonly hiddenIds: readonly string[];
  readonly hiddenThroughSequence: number;
  readonly nextBeforeSequence: number | null;
  readonly nextAfterSequence: number;
  readonly hasMoreHistory: boolean;
  readonly historyLoaded: boolean;
  readonly pendingSend: PendingSend | null;
  readonly queuedSends: readonly PendingSend[];
}

@Injectable({ providedIn: 'root' })
export class MessagingStore {
  private readonly api = inject(MessagingApi);
  private readonly auth = inject(AuthSessionStore);
  private readonly outbox = new MessagingOutbox();
  private readonly outboxReady = signal(false);
  private readonly enqueueBusy = signal(false);
  private readonly scope = new FeatureStoreScope();

  private conversationEpoch = 0;

  private sendQueueRunning = false;
  private sendQueueVersion = 0;

  readonly queueRunning = signal(false);

  private historyRefreshRunning = false;
  private messageReadEpoch = 0;

  private receiptQueue: Promise<unknown> = Promise.resolve();
  private typingQueue: Promise<unknown> = Promise.resolve();

  get conversationContextVersion(): number {
    return this.conversationEpoch;
  }

  private captureConversationContext() {
    return {
      generation: this.scope.generation(),
      revision: this.scope.revision(),
      epoch: this.conversationEpoch,
      conversationId: this.activeConversationId(),
    };
  }

  private isConversationContextCurrent(
    context: ReturnType<
      MessagingStore['captureConversationContext']
    >,
  ): boolean {
    return this.scope.authenticated()
      && this.isCurrentOwner()
      && context.generation === this.scope.generation()
      && context.revision === this.scope.revision()
      && context.epoch === this.conversationEpoch
      && context.conversationId === this.activeConversationId();
  }

  private invalidateConversationContext(): void {
    this.outboxReady.set(false);
    this.enqueueBusy.set(false);
    this.conversationEpoch++;
    this.sendQueueVersion++;
    this.sendQueueRunning = false;
    this.queueRunning.set(false);
    this.messageReadEpoch++;

    // Preserve queue ordering while previous requests settle.
    // Captured conversation contexts reject obsolete tasks.
  }

  private readonly action = new SocialActionResource(
    this.scope,
    'messaging.action',
  );

  private readonly typingAction = new SocialActionResource(
    this.scope,
    'messaging.typingAction',
  );

  private readonly receiptAction = new SocialActionResource(
    this.scope,
    'messaging.receiptAction',
  );

  readonly conversations =
    new FeatureResource<ConversationListResponse>(
      this.scope,
      'messaging.conversations',
    );

  readonly hasMoreConversations = computed(() =>
    this.conversations.data()?.hasNextPage ?? false,
  );

  readonly conversation =
    new FeatureResource<ConversationResponse>(
      this.scope,
      'messaging.conversation',
    );

  private readonly history =
    new FeatureResource<MessageHistoryResponse>(
      this.scope,
      'messaging.history',
    );

  private readonly synchronization =
    new FeatureResource<MessageSyncResponse>(
      this.scope,
      'messaging.sync',
    );

  readonly incomingRequests =
    new FeatureResource<MessageRequestListResponse>(
      this.scope,
      'messaging.incoming',
    );

  readonly outgoingRequests =
    new FeatureResource<MessageRequestListResponse>(
      this.scope,
      'messaging.outgoing',
    );

  readonly hasMoreIncomingRequests = computed(() =>
    this.incomingRequests.data()?.hasNextPage ?? false,
  );

  readonly hasMoreOutgoingRequests = computed(() =>
    this.outgoingRequests.data()?.hasNextPage ?? false,
  );

  readonly receipts =
    new FeatureResource<ConversationReceiptResponse>(
      this.scope,
      'messaging.receipts',
    );

  readonly typing =
    new FeatureResource<TypingStatusResponse>(
      this.scope,
      'messaging.typing',
    );

  readonly unread =
    new FeatureResource<UnreadMessagesResponse>(
      this.scope,
      'messaging.unread',
    );

  private readonly internalState =
    signal<ConversationState>(this.initialState());

  readonly state = computed(() =>
    this.isCurrentOwner()
      ? this.internalState()
      : this.initialState(),
  );

  readonly activeConversationId = computed(() =>
    this.state().conversationId,
  );

  readonly messages = computed(() =>
    this.state().messages,
  );

  readonly pendingSend = computed(() =>
    this.state().pendingSend,
  );

  readonly pendingMessages = computed(() => {
    const state = this.state();

    const confirmed = new Set(
      state.messages
        .filter(message => message.isMine)
        .map(message => message.clientMessageId),
    );

    return [
      ...(state.pendingSend ? [state.pendingSend] : []),
      ...state.queuedSends,
    ].filter(
      item => !confirmed.has(item.request.clientMessageId),
    );
  });

  readonly busy = this.action.busy;
  readonly error = this.action.error;

  readonly loadingHistory = this.history.loading;
  readonly historyError = this.history.error;

  readonly synchronizing = this.synchronization.loading;
  readonly synchronizationError = this.synchronization.error;

  readonly hasMoreHistory = computed(() =>
    this.state().hasMoreHistory,
  );

  readonly canRetrySend = computed(() =>
    !this.busy()
      && !this.queueRunning()
      && this.outboxReady()
      && !this.enqueueBusy()
      && this.pendingSend() !== null,
  );

  readonly conversationItems = computed(() =>
    this.conversations.data()?.items ?? [],
  );

  readonly unreadCount = computed(() =>
    this.unread.data()?.unreadMessages ?? 0,
  );

  readonly pendingRequestCount = computed(() =>
    this.unread.data()?.pendingMessageRequests ?? 0,
  );

  readonly canSend = computed(() =>
    this.canCompose()
    && this.outboxReady()
    && !this.enqueueBusy()
    && (!this.busy() || this.queueRunning())
    && this.pendingMessages().length < 100
    && (!this.pendingSend() || this.queueRunning())
    && (
      !this.pendingSend()
      || this.conversation.data()?.requiresMessageRequest !== true
    ),
  );

  readonly canCompose = computed(() => {
    const conversation = this.conversation.data();

    return this.scope.authenticated()
      && this.isCurrentOwner()
      && conversation !== null
      && conversation.conversationId
        === this.activeConversationId()
      && (
        conversation.canSendDirectly
        || conversation.requiresMessageRequest
      );
  });

  constructor() {
    effect(() => {
      this.scope.generation();
      this.scope.revision();

      untracked(() => {
        if (!this.isCurrentOwner()) {
          this.invalidateConversationContext();
          this.internalState.set(this.initialState());
        }
      });
    });
  }

  private loadPagedList<T, P extends MessagingPage<T>>(
    resource: FeatureResource<P>,
    request: (page: number, pageSize: number) => Observable<P>,
    identity: (item: T) => string,
    page: number,
    pageSize: number,
  ): Promise<P | null> {
    this.scope.synchronize();

    if (
      !this.scope.authenticated()
      || !Number.isSafeInteger(page)
      || page < 1
      || !Number.isSafeInteger(pageSize)
      || pageSize < 1
      || pageSize > 100
    ) {
      return Promise.resolve(null);
    }

    const previous = resource.data();

    if (
      page > 1
      && (
        resource.loading()
        || !previous
        || !previous.hasNextPage
        || previous.pageSize !== pageSize
        || page !== previous.page + 1
      )
    ) {
      return Promise.resolve(null);
    }

    const targetPage = page === 1
      ? previous?.pageSize === pageSize
        ? Math.max(1, previous.page)
        : 1
      : page;

    const readPage = (requestedPage: number) =>
      request(requestedPage, pageSize).pipe(
        map(response => {
          if (
            response.page !== requestedPage
            || response.pageSize !== pageSize
            || response.items.length > pageSize
            || (
              response.hasNextPage
              && response.items.length === 0
            )
          ) {
            throw new ApiError(
              'invalidResponse',
              null,
              'INVALID_PAGINATION_RESPONSE',
            );
          }

          return response;
        }),
      );

    return resource.load(
      () => readPage(1).pipe(
        expand(response =>
          response.hasNextPage
          && response.page < targetPage
            ? readPage(response.page + 1)
            : EMPTY,
          1,
        ),
        reduce(
          (accumulator: P | null, response: P): P => {
            const items = new Map<string, T>();

            for (const item of accumulator?.items ?? []) {
              items.set(identity(item), item);
            }

            for (const item of response.items) {
              items.set(identity(item), item);
            }

            return {
              ...response,
              items: [...items.values()],
            } as P;
          },
          null as P | null,
        ),
        map(response => {
          if (!response) {
            throw new ApiError(
              'invalidResponse',
              null,
              'INVALID_PAGINATION_RESPONSE',
            );
          }

          return response;
        }),
      ),
      { preserveData: true },
    );
  }

  loadConversations(page = 1, pageSize = 20) {
    return this.loadPagedList<
      ConversationListResponse['items'][number],
      ConversationListResponse
    >(
      this.conversations,
      (requestedPage, size) =>
        this.api.getConversations({
          page: requestedPage,
          pageSize: size,
        }),
      item => item.conversationId,
      page,
      pageSize,
    );
  }

  loadMoreConversations() {
    const current = this.conversations.data();

    if (!current?.hasNextPage || this.conversations.loading()) {
      return Promise.resolve(null);
    }

    return this.loadConversations(
      current.page + 1,
      current.pageSize,
    );
  }

  loadUnread() {
    return this.unread.load(() =>
      this.api.getUnread(),
    );
  }

  loadIncomingRequests(page = 1, pageSize = 20) {
    return this.loadPagedList<
      MessageRequestListResponse['items'][number],
      MessageRequestListResponse
    >(
      this.incomingRequests,
      (requestedPage, size) =>
        this.api.getIncomingRequests(requestedPage, size),
      item => item.requestId,
      page,
      pageSize,
    );
  }

  loadMoreIncomingRequests() {
    const current = this.incomingRequests.data();

    if (!current?.hasNextPage || this.incomingRequests.loading()) {
      return Promise.resolve(null);
    }

    return this.loadIncomingRequests(
      current.page + 1,
      current.pageSize,
    );
  }

  loadOutgoingRequests(page = 1, pageSize = 20) {
    return this.loadPagedList<
      MessageRequestListResponse['items'][number],
      MessageRequestListResponse
    >(
      this.outgoingRequests,
      (requestedPage, size) =>
        this.api.getOutgoingRequests(requestedPage, size),
      item => item.requestId,
      page,
      pageSize,
    );
  }

  loadMoreOutgoingRequests() {
    const current = this.outgoingRequests.data();

    if (!current?.hasNextPage || this.outgoingRequests.loading()) {
      return Promise.resolve(null);
    }

    return this.loadOutgoingRequests(
      current.page + 1,
      current.pageSize,
    );
  }

  async openConversation(target: SocialTargetRequest) {
    this.prepare();

    if (
      !this.scope.authenticated()
      || this.busy()
      || this.pendingSend()
      || this.enqueueBusy()
    ) {
      return null;
    }

    const context = this.captureConversationContext();

    const result = await this.action.execute(() =>
      this.api.openConversation(target),
    );

    if (
      !result
      || !this.isConversationContextCurrent(context)
    ) {
      return null;
    }

    return this.selectConversation(result.conversationId);
  }

  async selectConversation(conversationId: string) {
    this.prepare();

    if (
      !this.scope.authenticated()
      || !isGuid(conversationId)
      || this.busy()
      || this.pendingSend()
      || this.enqueueBusy()
    ) {
      return null;
    }

    this.clearConversationState();

    this.internalState.update(state => ({
      ...state,
      conversationId,
    }));

    const context = this.captureConversationContext();
    const result = await this.loadConversation();

    if (
      !result
      || !this.isConversationContextCurrent(context)
    ) {
      return null;
    }

    await this.loadHistory();
    const owner = this.auth.userId();
    if (owner === null || !this.isConversationContextCurrent(context)) return null;
    try {
      const pending = await this.outbox.load(owner, conversationId);
      if (!this.isConversationContextCurrent(context)) return null;
      this.internalState.update(state => ({
        ...state,
        pendingSend: pending[0] ?? null,
        queuedSends: pending.slice(1),
      }));
      this.outboxReady.set(true);
    } catch {
      // Fail closed: do not accept messages that cannot be persisted.
      return null;
    }

    return this.isConversationContextCurrent(context)
      ? result
      : null;
  }

  loadConversation() {
    const id = this.activeConversationId();

    if (!id) {
      return Promise.resolve(null);
    }

    return this.conversation.load(() =>
      this.api.getConversation(id).pipe(
        map(result => {
          this.ensureConversation(id, result.conversationId);
          return result;
        }),
      ),
      { preserveData: this.conversation.data()?.conversationId === id },
    );
  }

  async loadHistory(pageSize = 50) {
    this.prepare();

    const context = this.captureConversationContext();
    const readEpoch = this.messageReadEpoch;
    const id = context.conversationId;

    if (
      !id
      || this.historyRefreshRunning
      || this.loadingHistory()
      || this.synchronizing()
      || this.busy()
    ) {
      return null;
    }

    const current = this.state();

    if (
      current.historyLoaded
      && !current.hasMoreHistory
    ) {
      return null;
    }

    const result = await this.history.load(
      () => this.api.getMessages(id, {
        beforeSequence:
          current.nextBeforeSequence ?? undefined,
        pageSize,
      }).pipe(
        map(response => {
          this.ensureConversation(
            id,
            response.conversationId,
          );

          if (
            response.hasMore
            && (
              response.nextBeforeSequence === null
              || (
                current.nextBeforeSequence !== null
                && response.nextBeforeSequence
                  >= current.nextBeforeSequence
              )
            )
          ) {
            throw new ApiError(
              'invalidResponse',
              null,
              'INVALID_MESSAGE_HISTORY_CURSOR',
            );
          }

          return response;
        }),
      ),
      { exclusive: true },
    );

    if (
      result
      && this.isConversationContextCurrent(context)
      && readEpoch === this.messageReadEpoch
    ) {
      this.mergeMessages(id, result.messages);

      this.internalState.update(state => ({
        ...state,
        historyLoaded: true,
        hasMoreHistory: result.hasMore,
        nextBeforeSequence: result.nextBeforeSequence,
        nextAfterSequence: current.historyLoaded
          ? state.nextAfterSequence
          : Math.max(
              state.nextAfterSequence,
              ...result.messages.map(message =>
                message.sequence,
              ),
            ),
      }));
    }

    return result;
  }

  async synchronizeAllMessages(): Promise<boolean> {
    this.prepare();

    const context = this.captureConversationContext();
    const readEpoch = this.messageReadEpoch;

    const current = () =>
      this.isConversationContextCurrent(context)
      && readEpoch === this.messageReadEpoch;

    if (!context.conversationId || !current()) {
      return false;
    }

    if (!this.state().historyLoaded) {
      const loaded = await this.loadHistory();

      if (!loaded || !current()) {
        return false;
      }
    }

    // Bound each synchronization pass.
    // The next pass continues from the saved cursor.
    for (let page = 0; page < 20; page++) {
      if (!current() || this.busy()) {
        return false;
      }

      const response = await this.syncMessages(50);

      if (!response || !current()) {
        return false;
      }

      if (!response.hasMore) {
        return true;
      }
    }

    return false;
  }

  async syncMessages(pageSize = 50) {
    this.prepare();

    const context = this.captureConversationContext();
    const readEpoch = this.messageReadEpoch;
    const id = context.conversationId;

    if (
      !id
      || this.historyRefreshRunning
      || this.synchronizing()
      || this.loadingHistory()
      || this.busy()
      || !this.state().historyLoaded
    ) {
      return null;
    }

    const afterSequence = this.state().nextAfterSequence;

    const result = await this.synchronization.load(
      () => this.api.syncMessages(id, {
        afterSequence,
        pageSize,
      }).pipe(
        map(response => {
          this.ensureConversation(
            id,
            response.conversationId,
          );

          if (
            response.nextAfterSequence < afterSequence
            || (
              response.hasMore
              && response.nextAfterSequence === afterSequence
            )
          ) {
            throw new ApiError(
              'invalidResponse',
              null,
              'INVALID_MESSAGE_SYNC_CURSOR',
            );
          }

          return response;
        }),
      ),
      { exclusive: true },
    );

    if (
      result
      && this.isConversationContextCurrent(context)
      && readEpoch === this.messageReadEpoch
    ) {
      this.mergeMessages(id, result.messages);

      this.internalState.update(state => ({
        ...state,
        nextAfterSequence: Math.max(
          state.nextAfterSequence,
          result.nextAfterSequence,
        ),
      }));
    }

    return result;
  }

  async sendMessage(content: string): Promise<boolean> {
    this.prepare();

    const id = this.activeConversationId();
    const text = content.trim();

    if (
      !id
      || !this.canSend()
      || !text
      || text.length > 1000
    ) {
      return Promise.resolve(false);
    }

    const pending: PendingSend = {
      conversationId: id,
      request: {
        clientMessageId: createOperationId(),
        content: text,
      },
      createdAtUtc: new Date().toISOString(),
    };

    const owner = this.auth.userId();
    const context = this.captureConversationContext();
    if (owner === null) return false;
    this.enqueueBusy.set(true);
    try {
      await this.outbox.add(owner, pending);
    } catch {
      return false;
    } finally {
      if (this.isConversationContextCurrent(context)) this.enqueueBusy.set(false);
    }
    if (!this.isConversationContextCurrent(context)) return false;
    const wasEmpty = this.pendingSend() === null;

    this.internalState.update(state => ({
      ...state,
      pendingSend: state.pendingSend ?? pending,
      queuedSends: state.pendingSend
        ? [...state.queuedSends, pending]
        : state.queuedSends,
    }));

    if (wasEmpty) {
      void this.drainSendQueue();
    }

    return Promise.resolve(true);
  }

  async retryPendingSend(): Promise<boolean> {
    this.prepare();

    if (
      !this.pendingSend()
      || this.busy()
      || this.sendQueueRunning
      || this.enqueueBusy()
      || !this.outboxReady()
    ) {
      return false;
    }

    return this.drainSendQueue();
  }

  private async drainSendQueue(): Promise<boolean> {
    if (this.sendQueueRunning || this.busy()) {
      return false;
    }

    const context = this.captureConversationContext();
    const owner = this.auth.userId();
    if (owner === null) return false;
    const version = ++this.sendQueueVersion;

    this.sendQueueRunning = true;
    this.queueRunning.set(true);

    let succeeded = false;

    try {
      while (
        version === this.sendQueueVersion
        && this.isConversationContextCurrent(context)
      ) {
        const pending = this.pendingSend();

        if (!pending) break;

        const result = await this.executeSend(pending);

        if (
          version !== this.sendQueueVersion
          || !this.isConversationContextCurrent(context)
        ) {
          return false;
        }

        if (!result) {
          return false;
        }
        try {
          await this.outbox.remove(owner, pending);
        } catch {
          // The server acknowledged the message. Replaying its ID is safe.
          if (this.isConversationContextCurrent(context)) this.outboxReady.set(false);
          return false;
        }
        succeeded = true;
      }

      return succeeded;
    } finally {
      if (version === this.sendQueueVersion) {
        this.sendQueueRunning = false;
        this.queueRunning.set(false);

        if (
          succeeded
          && this.isConversationContextCurrent(context)
        ) {
          void this.loadConversation();
          void this.loadConversations();
          void this.loadUnread();
          void this.loadReceipts();
        }
      }
    }
  }

  editMessage(messageId: string, content: string) {
    const id = this.activeConversationId();
    const message = this.findMessage(messageId);
    const text = content.trim();

    if (
      !id
      || !message?.isMine
      || message.deletedForEveryoneAtUtc
      || !text
      || text.length > 1000
    ) {
      return Promise.resolve(null);
    }

    return this.action.execute(
      () => this.api.editMessage(
        id,
        messageId,
        {
          content: text,
          version: message.version,
        },
      ).pipe(
        map(result => {
          this.ensureConversation(
            id,
            result.conversationId,
          );

          if (result.messageId !== messageId) {
            throw new ApiError(
              'invalidResponse',
              null,
              'MESSAGE_ID_MISMATCH',
            );
          }

          return result;
        }),
      ),
      result => {
        this.mergeMessages(id, [result]);
        void this.loadConversations();
      },
    );
  }

  deleteForEveryone(messageId: string) {
    const id = this.activeConversationId();
    const message = this.findMessage(messageId);

    if (!id || !message?.isMine) {
      return Promise.resolve(null);
    }

    return this.action.execute(
      () => this.api.deleteForEveryone(
        id,
        messageId,
        { version: message.version },
      ).pipe(
        map(result => {
          if (result.messageId !== messageId) {
            throw new ApiError(
              'invalidResponse',
              null,
              'MESSAGE_ID_MISMATCH',
            );
          }

          return result;
        }),
      ),
      result => {
        if (result.deleted) {
          this.invalidateMessageReads();

          this.internalState.update(state => ({
            ...state,
            messages: state.messages.map(item =>
              item.messageId === messageId
                ? {
                    ...item,
                    content: null,
                    systemPayloadJson: null,
                    deletedForEveryoneAtUtc:
                      result.deletedAtUtc,
                  }
                : item,
            ),
          }));

          void this.loadConversations();
        }
      },
    );
  }

  deleteForSelf(messageId: string) {
    const id = this.activeConversationId();

    if (!id || !this.findMessage(messageId)) {
      return Promise.resolve(null);
    }

    return this.action.execute(
      () => this.api.deleteForSelf(id, messageId).pipe(
        map(result => {
          if (result.messageId !== messageId) {
            throw new ApiError(
              'invalidResponse',
              null,
              'MESSAGE_ID_MISMATCH',
            );
          }

          return result;
        }),
      ),
      result => {
        if (result.deleted) {
          this.invalidateMessageReads();

          this.internalState.update(state => ({
            ...state,
            hiddenIds: [
              ...new Set([
                ...state.hiddenIds,
                messageId,
              ]),
            ],
            messages: state.messages.filter(message =>
              message.messageId !== messageId,
            ),
          }));

          void this.loadConversations();
          void this.loadUnread();
        }
      },
    );
  }

  clearConversation() {
    const id = this.activeConversationId();

    if (!id || this.pendingSend() || this.enqueueBusy()) {
      return Promise.resolve(null);
    }

    return this.action.execute(
      () => this.api.clearConversation(id).pipe(
        map(result => {
          this.ensureConversation(
            id,
            result.conversationId,
          );

          return result;
        }),
      ),
      result => {
        this.invalidateMessageReads();

        this.internalState.update(state => ({
          ...state,
          hiddenThroughSequence: Math.max(
            state.hiddenThroughSequence,
            result.hiddenThroughSequence,
          ),
          messages: state.messages.filter(message =>
            message.sequence > result.hiddenThroughSequence,
          ),
          nextBeforeSequence: null,
          nextAfterSequence: Math.max(
            state.nextAfterSequence,
            result.hiddenThroughSequence,
          ),
          hasMoreHistory: false,
          historyLoaded: true,
        }));

        void this.loadConversations();
        void this.loadUnread();
      },
    );
  }

  updateMute(request: UpdateConversationMuteRequest) {
    const id = this.activeConversationId();

    if (!id) {
      return Promise.resolve(null);
    }

    return this.action.execute(
      () => this.api.updateMute(id, request),
      () => {
        void this.loadConversations();
      },
    );
  }

  reportMessage(
    messageId: string,
    request: ReportMessageRequest,
  ) {
    const id = this.activeConversationId();

    if (!id) {
      return Promise.resolve(null);
    }

    return this.action.execute(() =>
      this.api.reportMessage(id, messageId, request),
    );
  }

  acceptRequest(requestId: string) {
    return this.action.execute(
      () => this.api.acceptRequest(requestId),
      () => this.refreshAfterRequestChange(),
    );
  }

  rejectRequest(requestId: string) {
    return this.action.execute(
      () => this.api.rejectRequest(requestId),
      () => this.refreshAfterRequestChange(),
    );
  }

  cancelRequest(requestId: string) {
    return this.action.execute(
      () => this.api.cancelRequest(requestId),
      () => this.refreshAfterRequestChange(),
    );
  }

  loadReceipts() {
    const id = this.activeConversationId();

    if (!id) {
      return Promise.resolve(null);
    }

    return this.receipts.load(() =>
      this.api.getReceipts(id).pipe(
        map(result => {
          this.ensureConversation(id, result.conversationId);
          return result;
        }),
      ),
    );
  }

  markDelivered(sequence: number) {
    return this.enqueueReceipt('delivered', sequence);
  }

  markRead(sequence: number) {
    return this.enqueueReceipt('read', sequence);
  }

  private enqueueReceipt(
    kind: 'delivered' | 'read',
    sequence: number,
  ) {
    this.prepare();

    const context = this.captureConversationContext();
    const id = context.conversationId;

    if (
      !id
      || !this.scope.authenticated()
      || !Number.isSafeInteger(sequence)
      || sequence < 0
    ) {
      return Promise.resolve(null);
    }

    const execute = async () => {
      if (!this.isConversationContextCurrent(context)) {
        return null;
      }

      const result = await this.receiptAction.execute(
        () => (
          kind === 'read'
            ? this.api.markRead(id, sequence)
            : this.api.markDelivered(id, sequence)
        ).pipe(
          map(response => {
            this.ensureConversation(
              id,
              response.conversationId,
            );

            return response;
          }),
        ),
      );

      if (
        !result
        || !this.isConversationContextCurrent(context)
      ) {
        return null;
      }

      await this.loadReceipts();

      if (!this.isConversationContextCurrent(context)) {
        return null;
      }

      if (kind === 'read') {
        void this.loadUnread();
        void this.loadConversations();
      }

      return result;
    };

    const task = this.receiptQueue.then(execute, execute);

    this.receiptQueue = task.then(
      () => undefined,
      () => undefined,
    );

    return task;
  }

  loadTyping() {
    const id = this.activeConversationId();

    if (!id) {
      return Promise.resolve(null);
    }

    return this.typing.load(() =>
      this.api.getTyping(id).pipe(
        map(result => {
          this.ensureConversation(id, result.conversationId);
          return result;
        }),
      ),
    );
  }

  updateTyping(isTyping: boolean) {
    this.prepare();

    const context = this.captureConversationContext();
    const id = context.conversationId;

    if (!id || !this.scope.authenticated()) {
      return Promise.resolve(null);
    }

    const execute = async () => {
      if (!this.isConversationContextCurrent(context)) {
        return null;
      }

      const result = await this.typingAction.execute(() =>
        this.api.updateTyping(id, isTyping),
      );

      return this.isConversationContextCurrent(context)
        ? result
        : null;
    };

    const task = this.typingQueue.then(execute, execute);

    this.typingQueue = task.then(
      () => undefined,
      () => undefined,
    );

    return task;
  }

  closeConversation(): boolean {
    if (this.busy() || this.pendingSend() || this.enqueueBusy()) {
      return false;
    }

    this.clearConversationState();

    return true;
  }

  reset(): void {
    this.invalidateConversationContext();
    this.scope.reset();
    this.internalState.set(this.initialState());
  }

  private executeSend(pending: PendingSend) {
    const id = pending.conversationId;

    return this.action.execute(
      () => this.api.sendMessage(
        id,
        pending.request,
      ).pipe(
        map(result => {
          this.ensureConversation(
            id,
            result.message.conversationId,
          );

          if (
            result.message.clientMessageId
              !== pending.request.clientMessageId
          ) {
            throw new ApiError(
              'invalidResponse',
              null,
              'CLIENT_MESSAGE_ID_MISMATCH',
            );
          }

          return result;
        }),
      ),
      result => {
        const current = this.pendingSend();

        if (
          !current
          || current.conversationId !== id
          || current.request.clientMessageId
            !== pending.request.clientMessageId
          || this.activeConversationId() !== id
        ) {
          return;
        }

        this.mergeMessages(id, [result.message]);

        this.internalState.update(state => ({
          ...state,
          pendingSend: state.queuedSends[0] ?? null,
          queuedSends: state.queuedSends.slice(1),
        }));
      },
    );
  }

  async refreshLoadedMessages(): Promise<boolean> {
    this.prepare();

    const context = this.captureConversationContext();
    const readEpoch = this.messageReadEpoch;
    const id = context.conversationId;

    if (
      !id
      || this.historyRefreshRunning
      || this.loadingHistory()
      || this.synchronizing()
      || this.busy()
    ) {
      return false;
    }

    const snapshot = this.state();

    if (!snapshot.historyLoaded) {
      return (await this.loadHistory()) !== null;
    }

    const oldestSequence = snapshot.messages.reduce(
      (oldest, message) =>
        Math.min(oldest, message.sequence),
      snapshot.nextAfterSequence + 1,
    );

    const incoming = new Map<string, MessageResponse>();

    let beforeSequence: number | undefined;
    let completed = false;

    const current = () =>
      this.isConversationContextCurrent(context)
      && readEpoch === this.messageReadEpoch
      && !this.busy();

    this.historyRefreshRunning = true;

    try {
      while (current()) {
        const response = await firstValueFrom(
          this.api.getMessages(id, {
            beforeSequence,
            pageSize: 50,
          }),
        );

        if (!current()) {
          return false;
        }

        this.ensureConversation(
          id,
          response.conversationId,
        );

        for (const message of response.messages) {
          this.ensureConversation(
            id,
            message.conversationId,
          );

          if (message.sequence >= oldestSequence) {
            incoming.set(message.messageId, message);
          }
        }

        const reachedOldest = response.messages.some(
          message => message.sequence <= oldestSequence,
        );

        if (!response.hasMore || reachedOldest) {
          completed = true;
          break;
        }

        const next = response.nextBeforeSequence;

        if (
          next === null
          || (
            beforeSequence !== undefined
            && next >= beforeSequence
          )
        ) {
          return false;
        }

        beforeSequence = next;
      }

      if (!completed || !current()) {
        return false;
      }

      // Only reconcile messages covered by the original
      // snapshot. Preserve messages added during the request.
      const originalIds = new Set(
        snapshot.messages.map(message => message.messageId),
      );

      this.internalState.update(state => ({
        ...state,
        messages: state.messages.filter(message =>
          !originalIds.has(message.messageId)
          || message.sequence < oldestSequence
          || incoming.has(message.messageId),
        ),
      }));

      // Preserve version checks and pagination cursors.
      this.mergeMessages(id, [...incoming.values()]);

      return true;
    } catch {
      return false;
    } finally {
      this.historyRefreshRunning = false;
    }
  }

  private mergeMessages(
    conversationId: string,
    incoming: readonly MessageResponse[],
  ): void {
    if (
      !this.isCurrentOwner()
      || this.activeConversationId() !== conversationId
    ) {
      return;
    }

    this.internalState.update(state => {
      const byId = new Map(
        state.messages.map(message => [
          message.messageId,
          message,
        ]),
      );

      const hidden = new Set(state.hiddenIds);

      for (const message of incoming) {
        if (
          message.conversationId !== conversationId
          || hidden.has(message.messageId)
          || message.sequence <= state.hiddenThroughSequence
        ) {
          continue;
        }

        const previous = byId.get(message.messageId);

        if (
          previous?.deletedForEveryoneAtUtc
          && !message.deletedForEveryoneAtUtc
        ) {
          continue;
        }

        if (
          !previous
          || message.version > previous.version
          || (
            message.version === previous.version
            && !previous.deletedForEveryoneAtUtc
            && message.deletedForEveryoneAtUtc
          )
        ) {
          byId.set(message.messageId, message);
        }
      }

      return {
        ...state,
        messages: [...byId.values()].sort(
          (left, right) => left.sequence - right.sequence,
        ),
      };
    });
  }

  private findMessage(messageId: string) {
    return this.messages().find(message =>
      message.messageId === messageId,
    );
  }

  private invalidateMessageReads(): void {
    this.messageReadEpoch++;
    this.history.reset();
    this.synchronization.reset();
  }

  private refreshAfterRequestChange(): void {
    void this.loadIncomingRequests();
    void this.loadOutgoingRequests();
    void this.loadConversations();
    void this.loadConversation();
    void this.loadUnread();
  }

  private clearConversationState(): void {
    this.invalidateConversationContext();
    this.conversation.reset();
    this.history.reset();
    this.synchronization.reset();
    this.receipts.reset();
    this.typing.reset();

    this.internalState.set(this.initialState());
  }

  private ensureConversation(
    expected: string,
    actual: string,
  ): void {
    if (expected !== actual) {
      throw new ApiError(
        'invalidResponse',
        null,
        'CONVERSATION_ID_MISMATCH',
      );
    }
  }

  private prepare(): void {
    this.scope.synchronize();

    if (!this.isCurrentOwner()) {
      this.invalidateConversationContext();
      this.internalState.set(this.initialState());
    }
  }

  private isCurrentOwner(): boolean {
    const state = this.internalState();

    return this.scope.isCurrentOwner()
      && state.generation === this.scope.generation()
      && state.revision === this.scope.revision();
  }

  private initialState(): ConversationState {
    return {
      generation: this.scope.generation(),
      revision: this.scope.revision(),
      conversationId: null,
      messages: [],
      hiddenIds: [],
      hiddenThroughSequence: 0,
      nextBeforeSequence: null,
      nextAfterSequence: 0,
      hasMoreHistory: true,
      historyLoaded: false,
      pendingSend: null,
      queuedSends: [],
    };
  }
}
