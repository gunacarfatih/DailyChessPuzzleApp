import { createOperationId } from './operation-id';
import { AuthSessionStore } from './auth-session-store';
import { ClientId } from './client-id';
import { PendingOperationStorage } from './pending-operation-storage';
import {
  computed,
  effect,
  inject,
  Injectable,
  signal,
  untracked,
} from '@angular/core';

import { map } from 'rxjs';

import { BattleApi } from './battle-api';
import { FeatureStoreScope } from './feature-store-scope';
import { FeatureResource } from './feature-resource';
import { SocialActionResource } from './social-action-resource';

import { ApiError } from '../models/api-error';
import {
  isGuid,
  isUciMove,
  isRecord,
  isNonNegativeInteger,
  isPositiveInteger,
} from '../models/feature-validation';

import {
  BattleActionType,
  BattleMatchStatus,
  BattleQueueStatus,
} from '../models/battle';

import type {
  BattleActionRequest,
  BattleChangedDto,
  BattleDuration,
  BattleHistoryItemDto,
  BattleHistoryQuery,
  BattleInvitationDto,
  BattleProfileDto,
  BattleQueueTicketDto,
  BattleSendInvitationRequest,
  BattleSessionResponse,
} from '../models/battle';

function isStoredBattleAction(
  value: unknown,
): value is BattleActionRequest {
  if (!isRecord(value)) {
    return false;
  }

  const action = value['action'];
  const move = value['move'];

  if (
    !isGuid(value['operationId'])
    || !isNonNegativeInteger(value['version'])
    || !isNonNegativeInteger(value['puzzleId'])
    || !isNonNegativeInteger(value['puzzlePosition'])
    || !isNonNegativeInteger(value['currentMoveIndex'])
  ) {
    return false;
  }

  switch (action) {
    case BattleActionType.Move:
      return (
        isPositiveInteger(value['puzzleId'])
        && isUciMove(move)
      );

    case BattleActionType.Skip:
      return (
        isPositiveInteger(value['puzzleId'])
        && move === null
      );

    case BattleActionType.Forfeit:
      return move === null;

    default:
      return false;
  }
}

interface PendingBattleAction {
  readonly matchId: string;
  readonly request: BattleActionRequest;
}

interface BattleState {
  readonly generation: number;
  readonly revision: number;
  readonly session: BattleSessionResponse | null;
  readonly ticket: BattleQueueTicketDto | null;
  readonly queueStatus: BattleQueueStatus | null;
  readonly pending: PendingBattleAction | null;
}

@Injectable({ providedIn: 'root' })
export class BattleStore {
  private readonly api = inject(BattleApi);
  private readonly scope = new FeatureStoreScope();

  private readonly auth = inject(AuthSessionStore);
  private readonly clientId = inject(ClientId);

  private readonly pendingStorage =
    new PendingOperationStorage<BattleActionRequest>(
      'battle',
      isStoredBattleAction,
    );

  private readonly storageErrorState =
    signal<ApiError | null>(null);

  private readonly deferredBattleEvent =
    signal<BattleChangedDto | null>(null);

  private readonly deferredQueueRefresh =
    signal(false);

  private readonly eventDrainRunning =
    signal(false);

  private eventDrainSequence = 0;

  private readonly action = new SocialActionResource(
    this.scope,
    'battle.action',
  );

  private readonly matchResource =
    new FeatureResource<BattleSessionResponse | null>(
      this.scope,
      'battle.match',
    );

  private readonly queueResource =
    new FeatureResource<BattleQueueTicketDto | null>(
      this.scope,
      'battle.queue',
    );

  readonly incomingInvitations =
    new FeatureResource<BattleInvitationDto[]>(
      this.scope,
      'battle.incomingInvitations',
    );

  readonly outgoingInvitations =
    new FeatureResource<BattleInvitationDto[]>(
      this.scope,
      'battle.outgoingInvitations',
    );

  readonly invitation =
    new FeatureResource<BattleInvitationDto>(
      this.scope,
      'battle.invitation',
    );

  readonly profile =
    new FeatureResource<BattleProfileDto>(
      this.scope,
      'battle.profile',
    );

  readonly history =
    new FeatureResource<BattleHistoryItemDto[]>(
      this.scope,
      'battle.history',
    );

  private readonly internalState =
    signal<BattleState>(this.initialState());

  readonly state = computed(() =>
    this.isCurrentOwner()
      ? this.internalState()
      : this.initialState(),
  );

  readonly session = computed(() =>
    this.state().session,
  );

  readonly matchId = computed(() =>
    this.session()?.matchId ?? null,
  );

  readonly ticket = computed(() =>
    this.state().ticket,
  );

  readonly queueStatus = computed(() =>
    this.state().queueStatus,
  );

  readonly pending = computed(() =>
    this.state().pending,
  );

  readonly busy = this.action.busy;
  readonly error = computed(() =>
    this.isCurrentOwner()
      ? this.storageErrorState() ?? this.action.error()
      : null,
  );

  readonly recovering = this.matchResource.loading;
  readonly recoveryError = this.matchResource.error;

  readonly loadingQueue = this.queueResource.loading;
  readonly queueError = this.queueResource.error;

  readonly player = computed(() =>
    this.session()?.player ?? null,
  );

  readonly opponent = computed(() =>
    this.session()?.opponent ?? null,
  );

  readonly puzzle = computed(() =>
    this.session()?.puzzle ?? null,
  );

  readonly score = computed(() =>
    this.player()?.score ?? 0,
  );

  readonly opponentScore = computed(() =>
    this.opponent()?.score ?? 0,
  );

  readonly deadlineUtc = computed(() =>
    this.session()?.deadlineUtc ?? null,
  );

  readonly reconnectDeadlineUtc = computed(() =>
    this.session()?.reconnectDeadlineUtc ?? null,
  );

  readonly outcome = computed(() =>
    this.session()?.outcome ?? null,
  );

  readonly waiting = computed(() =>
    this.session()?.status === BattleMatchStatus.Waiting,
  );

  readonly active = computed(() =>
    this.session()?.status === BattleMatchStatus.Active,
  );

  readonly completed = computed(() =>
    this.session()?.status === BattleMatchStatus.Completed,
  );

  readonly cancelled = computed(() =>
    this.session()?.status === BattleMatchStatus.Cancelled,
  );

  readonly terminal = computed(() =>
    this.completed() || this.cancelled(),
  );

  readonly queued = computed(() =>
    this.ticket() !== null,
  );

  readonly canJoinQueue = computed(() =>
    this.scope.authenticated()
    && !this.busy()
    && !this.recovering()
    && !this.loadingQueue()
    && !this.pending()
    && !this.queued()
    && !this.waiting()
    && !this.active(),
  );

  readonly canReady = computed(() =>
    this.waiting()
    && !this.busy()
    && !this.recovering()
    && !this.pending(),
  );

  readonly canMove = computed(() =>
    this.active()
    && !this.busy()
    && !this.recovering()
    && !this.pending()
    && this.puzzle() !== null
    && !this.player()?.isForfeited
    && !this.player()?.isPuzzleSequenceExhausted,
  );

  readonly canSkip = this.canMove;

  readonly canForfeit = computed(() =>
    this.active()
    && !this.busy()
    && !this.recovering()
    && !this.pending()
    && !this.player()?.isForfeited,
  );

  readonly canRetry = computed(() =>
    this.pending() !== null
    && !this.busy()
    && !this.recovering(),
  );

  readonly incomingItems = computed(() =>
    this.incomingInvitations.data() ?? [],
  );

  readonly outgoingItems = computed(() =>
    this.outgoingInvitations.data() ?? [],
  );

  readonly historyItems = computed(() =>
    this.history.data() ?? [],
  );

  constructor() {
    effect(() => {
      this.scope.generation();
      this.scope.revision();

      untracked(() => {
        if (!this.isCurrentOwner()) {
          this.clearDeferredEvents();
          this.internalState.set(this.initialState());
        }

        this.restoreStoredPending();
      });
    });

    effect(() => {
      const authenticated = this.scope.authenticated();
      const busy = this.busy();
      const recovering = this.recovering();
      const loadingQueue = this.loadingQueue();
      const pending = this.pending();
      const battleEvent = this.deferredBattleEvent();
      const queueRefresh = this.deferredQueueRefresh();
      const running = this.eventDrainRunning();

      if (
        !authenticated
        || busy
        || recovering
        || loadingQueue
        || pending
        || running
        || (!battleEvent && !queueRefresh)
      ) {
        return;
      }

      untracked(() => {
        void this.drainDeferredEvents();
      });
    });
  }

  // ==================================================
  // MATCHMAKING
  // ==================================================

  joinQueue(durationSeconds: BattleDuration = 180) {
    this.prepare();

    if (
      !this.canJoinQueue()
      || !this.validDuration(durationSeconds)
    ) {
      return Promise.resolve(null);
    }

    return this.action.execute(
      () => this.api.joinQueue({ durationSeconds }),
      result => {
        this.queueResource.reset();

        this.internalState.update(state => ({
          ...state,
          ticket: result.entry,
          queueStatus: result.status,
        }));

        if (
          result.status === BattleQueueStatus.Matched
          || result.status === BattleQueueStatus.AlreadyInMatch
        ) {
          this.recoverAfterAction();
        }
      },
    );
  }

  async loadQueue() {
    this.prepare();

    if (
      !this.scope.authenticated()
      || this.busy()
      || this.loadingQueue()
      || this.pending()
    ) {
      return null;
    }

    const token = this.scope.begin('battle.queue.merge');

    try {
      const result = await this.queueResource.load(
        () => this.api.getQueue(),
        { exclusive: true },
      );

      if (
        !this.scope.isCurrent(token)
        || this.queueResource.state().phase !== 'ready'
        || this.busy()
      ) {
        return null;
      }

      this.internalState.update(state => ({
        ...state,
        ticket: result,
        queueStatus: result
          ? BattleQueueStatus.Queued
          : BattleQueueStatus.NotFound,
      }));

      return result;
    } finally {
      this.scope.finish(token);
    }
  }

  cancelQueue() {
    this.prepare();

    const ticket = this.ticket();

    if (
      !ticket
      || this.busy()
      || this.loadingQueue()
      || this.pending()
    ) {
      return Promise.resolve(null);
    }

    return this.action.execute(
      () => this.api.cancelQueue(ticket.ticketId),
      status => {
        this.queueResource.reset();
        this.scope.invalidate('battle.queue.merge');

        this.internalState.update(state => ({
          ...state,
          queueStatus: status,
          ticket:
            status === BattleQueueStatus.Cancelled
            || status === BattleQueueStatus.NotFound
            || status === BattleQueueStatus.Matched
            || status === BattleQueueStatus.AlreadyInMatch
              ? null
              : state.ticket,
        }));

        if (
          status === BattleQueueStatus.Matched
          || status === BattleQueueStatus.AlreadyInMatch
        ) {
          this.recoverAfterAction();
        }
      },
    );
  }

  // ==================================================
  // MATCH RECOVERY
  // ==================================================

  async recoverActiveMatch() {
    this.prepare();

    if (
      !this.scope.authenticated()
      || this.busy()
      || this.recovering()
    ) {
      return null;
    }

    const pending = this.pending();

    if (pending) {
      return this.loadMatch(pending.matchId);
    }

    const token = this.scope.begin('battle.match.merge');

    try {
      const result = await this.matchResource.load(
        () => this.api.getActiveMatch(),
        { exclusive: true },
      );

      if (
        !this.scope.isCurrent(token)
        || this.matchResource.state().phase !== 'ready'
        || this.busy()
      ) {
        return null;
      }

      if (result) {
        this.mergeSession(result, true);
      } else if (!this.terminal()) {
        this.internalState.update(state => ({
          ...state,
          session: null,
        }));
      }

      return result;
    } finally {
      this.scope.finish(token);
    }
  }

  async loadMatch(matchId: string) {
    this.prepare();

    const pending = this.pending();

    if (
      !this.scope.authenticated()
      || !isGuid(matchId)
      || this.busy()
      || this.recovering()
      || (pending !== null && pending.matchId !== matchId)
    ) {
      return null;
    }

    const current = this.session();

    if (
      current
      && !this.terminal()
      && current.matchId !== matchId
    ) {
      return null;
    }

    const token = this.scope.begin('battle.match.merge');

    try {
      const result = await this.matchResource.load(
        () => this.api.getMatch(matchId).pipe(
          map(response => {
            this.ensureMatch(matchId, response);
            return response;
          }),
        ),
        { exclusive: true },
      );

      if (
        result
        && this.scope.isCurrent(token)
        && !this.busy()
      ) {
        this.mergeSession(result, true);
      }

      return result;
    } finally {
      this.scope.finish(token);
    }
  }

  refreshMatch() {
    const matchId = this.matchId();

    return matchId
      ? this.loadMatch(matchId)
      : this.recoverActiveMatch();
  }

  // ==================================================
  // GAMEPLAY
  // ==================================================

  ready() {
    this.prepare();

    const matchId = this.matchId();

    if (!matchId || !this.canReady()) {
      return Promise.resolve(null);
    }

    return this.action.execute(
      () => this.api.ready(matchId).pipe(
        map(response => {
          this.ensureMatch(matchId, response);
          return response;
        }),
      ),
      response => {
        this.mergeSession(response);
      },
    );
  }

  submitMove(move: string) {
    if (!this.canMove() || !isUciMove(move)) {
      return Promise.resolve(null);
    }

    return this.submitAction(
      BattleActionType.Move,
      move,
    );
  }

  skip() {
    if (!this.canSkip()) {
      return Promise.resolve(null);
    }

    return this.submitAction(
      BattleActionType.Skip,
      null,
    );
  }

  forfeit() {
    if (!this.canForfeit()) {
      return Promise.resolve(null);
    }

    return this.submitAction(
      BattleActionType.Forfeit,
      null,
    );
  }

  retryPending() {
    this.prepare();

    const pending = this.pending();

    if (
      !pending
      || !this.canRetry()
      || !this.scope.authenticated()
      || (
        this.matchId() !== null
        && pending.matchId !== this.matchId()
      )
    ) {
      return Promise.resolve(null);
    }

    this.storageErrorState.set(null);

    if (!this.persistPending(pending)) {
      this.storageErrorState.set(
        new ApiError(
          'unknown',
          null,
          'PENDING_OPERATION_STORAGE_FAILED',
        ),
      );

      return Promise.resolve(null);
    }

    return this.executeAction(pending);
  }

  async restorePendingOperation():
    Promise<BattleSessionResponse | null> {
    this.prepare();

    const pending = this.pending();

    if (
      !pending
      || !this.scope.authenticated()
      || this.busy()
      || this.recovering()
    ) {
      return null;
    }

    const generation = this.scope.generation();
    const revision = this.scope.revision();
    const operationId = pending.request.operationId;

    const recovered = await this.loadMatch(pending.matchId);

    if (
      !recovered
      || recovered.matchId !== pending.matchId
      || generation !== this.scope.generation()
      || revision !== this.scope.revision()
      || !this.isCurrentOwner()
      || !this.scope.authenticated()
      || this.pending()?.request.operationId !== operationId
    ) {
      return null;
    }

    return this.retryPending();
  }

  private submitAction(
    action: BattleActionType,
    move: string | null,
  ) {
    this.prepare();

    const session = this.session();
    const puzzle = this.puzzle();

    if (
      !session
      || !this.scope.authenticated()
      || !this.active()
      || this.busy()
      || this.recovering()
      || this.pending()
    ) {
      return Promise.resolve(null);
    }

    if (
      action !== BattleActionType.Forfeit
      && !puzzle
    ) {
      return Promise.resolve(null);
    }

    const request: BattleActionRequest = {
      operationId: createOperationId(),
      version: session.player.actionVersion,
      puzzleId: puzzle?.puzzleId ?? 0,
      puzzlePosition:
        puzzle?.position ?? session.player.puzzlePosition,
      currentMoveIndex: puzzle?.currentMoveIndex ?? 0,
      action,
      move,
    };

    const pending: PendingBattleAction = {
      matchId: session.matchId,
      request,
    };

    this.storageErrorState.set(null);

    if (!this.persistPending(pending)) {
      this.storageErrorState.set(
        new ApiError(
          'unknown',
          null,
          'PENDING_OPERATION_STORAGE_FAILED',
        ),
      );

      return Promise.resolve(null);
    }

    this.internalState.update(state => ({
      ...state,
      pending,
    }));

    return this.executeAction(pending);
  }

  readonly localMove = signal<BattleSessionResponse | null>(null);

  private executeAction(pending: PendingBattleAction) {
    return this.action.execute(
      () => this.api.applyAction(
        pending.matchId,
        pending.request,
      ).pipe(
        map(response => {
          this.ensureMatch(
            pending.matchId,
            response,
          );

          if (
            response.player.actionVersion
              < pending.request.version
          ) {
            throw new ApiError(
              'invalidResponse',
              null,
              'STALE_BATTLE_ACTION_VERSION',
            );
          }

          return response;
        }),
      ),
      response => {
        this.mergeSession(response);
        if (pending.request.action === BattleActionType.Move) this.localMove.set(response);

        const current = this.pending();

        if (
          !current
          || current.request.operationId
            !== pending.request.operationId
        ) {
          return;
        }

        if (!this.clearPersistedPending(pending)) {
          this.storageErrorState.set(
            new ApiError(
              'unknown',
              null,
              'PENDING_OPERATION_CLEAR_FAILED',
            ),
          );

          return;
        }

        this.storageErrorState.set(null);

        this.internalState.update(state => ({
          ...state,
          pending: null,
        }));

        this.deferredQueueRefresh.set(true);
      },
    );
  }

  // ==================================================
  // INVITATIONS
  // ==================================================

  loadIncomingInvitations() {
    return this.incomingInvitations.load(() =>
      this.api.getIncomingInvitations(),
    );
  }

  loadOutgoingInvitations() {
    return this.outgoingInvitations.load(() =>
      this.api.getOutgoingInvitations(),
    );
  }

  loadInvitation(invitationId: string) {
    if (!isGuid(invitationId)) {
      return Promise.resolve(null);
    }

    return this.invitation.load(() =>
      this.api.getInvitation(invitationId).pipe(
        map(response => {
          this.ensureInvitation(invitationId, response);
          return response;
        }),
      ),
    );
  }

  sendInvitation(request: BattleSendInvitationRequest) {
    if (
      !this.validDuration(
        request.invitation.durationSeconds,
      )
      || this.pending()
    ) {
      return Promise.resolve(null);
    }

    return this.action.execute(
      () => this.api.sendInvitation(request),
      () => this.refreshInvitations(),
    );
  }

  acceptInvitation(invitationId: string) {
    if (
      !isGuid(invitationId)
      || this.active()
      || this.waiting()
      || this.pending()
    ) {
      return Promise.resolve(null);
    }

    return this.action.execute(
      () => this.api.acceptInvitation(invitationId).pipe(
        map(response => {
          this.ensureInvitation(invitationId, response);
          return response;
        }),
      ),
      response => {
        this.refreshInvitations();

        if (response.matchId) {
          this.recoverAfterAction(response.matchId);
        }
      },
    );
  }

  rejectInvitation(invitationId: string) {
    if (!isGuid(invitationId)) {
      return Promise.resolve(null);
    }

    return this.action.execute(
      () => this.api.rejectInvitation(invitationId),
      () => this.refreshInvitations(),
    );
  }

  cancelInvitation(invitationId: string) {
    if (!isGuid(invitationId)) {
      return Promise.resolve(null);
    }

    return this.action.execute(
      () => this.api.cancelInvitation(invitationId),
      () => this.refreshInvitations(),
    );
  }

  sendRematch(request: BattleSendInvitationRequest) {
    const session = this.session();

    if (!session || !this.terminal()) {
      return Promise.resolve(null);
    }

    return this.sendInvitation({
      ...request,
      invitation: {
        ...request.invitation,
        rematchOfId: session.matchId,
      },
    });
  }

  // ==================================================
  // PROFILE AND HISTORY
  // ==================================================

  loadProfile() {
    return this.profile.load(() =>
      this.api.getProfile(),
    );
  }

  loadHistory(query: BattleHistoryQuery = {}) {
    return this.history.load(() =>
      this.api.getHistory(query),
    );
  }

  // ==================================================
  // SIGNALR INTEGRATION ENTRY POINTS
  // ==================================================

  onBattleChanged(event: BattleChangedDto) {
    this.prepare();

    if (
      !this.scope.authenticated()
      || !isGuid(event.matchId)
      || !Number.isSafeInteger(event.version)
      || event.version < 0
    ) {
      return Promise.resolve(null);
    }

    const session = this.session();

    if (
      session?.matchId === event.matchId
      && event.version <= session.version
    ) {
      return Promise.resolve(null);
    }

    if (
      session
      && session.matchId !== event.matchId
      && !this.terminal()
    ) {
      this.deferredQueueRefresh.set(true);
      return this.drainDeferredEvents();
    }

    const previous = this.deferredBattleEvent();

    if (
      !previous
      || previous.matchId !== event.matchId
      || event.version > previous.version
    ) {
      this.deferredBattleEvent.set(event);
    }

    return this.drainDeferredEvents();
  }

  onQueueChanged() {
    this.prepare();

    if (!this.scope.authenticated()) {
      return Promise.resolve(null);
    }

    this.deferredQueueRefresh.set(true);

    return this.drainDeferredEvents();
  }

  private clearDeferredEvents(): void {
    this.storageErrorState.set(null);
    this.eventDrainSequence++;
    this.deferredBattleEvent.set(null);
    this.deferredQueueRefresh.set(false);
    this.eventDrainRunning.set(false);
  }

  private async drainDeferredEvents() {
    this.prepare();

    if (
      !this.scope.authenticated()
      || this.busy()
      || this.recovering()
      || this.loadingQueue()
      || this.pending()
      || this.eventDrainRunning()
    ) {
      return null;
    }

    const battleEvent = this.deferredBattleEvent();
    const queueRefresh = this.deferredQueueRefresh();

    if (!battleEvent && !queueRefresh) {
      return null;
    }

    const generation = this.scope.generation();
    const revision = this.scope.revision();
    const sequence = ++this.eventDrainSequence;

    const isCurrent = () =>
      sequence === this.eventDrainSequence
      && generation === this.scope.generation()
      && revision === this.scope.revision()
      && this.scope.authenticated()
      && this.isCurrentOwner();

    this.eventDrainRunning.set(true);

    try {
      if (battleEvent) {
        this.deferredBattleEvent.set(null);

        const current = this.session();

        if (
          current?.matchId !== battleEvent.matchId
          || current.version < battleEvent.version
        ) {
          const result = await this.loadMatch(
            battleEvent.matchId,
          );

          if (!isCurrent()) {
            return null;
          }

          if (
            !result
            || result.version < battleEvent.version
          ) {
            this.deferredQueueRefresh.set(true);
          }

          return result;
        }
      }

      if (this.deferredQueueRefresh()) {
        this.deferredQueueRefresh.set(false);

        const result = await this.refreshMatchmaking();

        return isCurrent() ? result : null;
      }

      return null;
    } finally {
      if (isCurrent()) {
        this.eventDrainRunning.set(false);
      }
    }
  }

  onInvitationsChanged() {
    this.refreshInvitations();
  }

  async refreshMatchmaking() {
    this.prepare();

    const generation = this.scope.generation();
    const revision = this.scope.revision();

    const match = await this.recoverActiveMatch();

    if (
      generation !== this.scope.generation()
      || revision !== this.scope.revision()
      || !this.scope.authenticated()
    ) {
      return null;
    }

    if (
      match?.status === BattleMatchStatus.Waiting
      || match?.status === BattleMatchStatus.Active
    ) {
      return match;
    }

    return this.loadQueue();
  }

  // ==================================================
  // STATE MANAGEMENT
  // ==================================================

  resetMatch(): boolean {
    this.prepare();

    if (
      this.busy()
      || this.recovering()
      || this.pending()
      || this.active()
      || this.waiting()
    ) {
      return false;
    }

    this.matchResource.reset();
    this.scope.invalidate('battle.match.merge');

    this.internalState.update(state => ({
      ...state,
      session: null,
    }));

    return true;
  }

  reset(): void {
    this.clearDeferredEvents();
    this.scope.reset();
    this.internalState.set(this.initialState());
  }

  private mergeSession(
    incoming: BattleSessionResponse,
    allowDifferentMatch = false,
  ): boolean {
    if (!this.isCurrentOwner()) {
      return false;
    }

    const previous = this.session();

    if (previous) {
      if (previous.matchId !== incoming.matchId) {
        if (!allowDifferentMatch || !this.terminal()) {
          return false;
        }
      } else {
        if (
          previous.isRatingFinalized === true &&
          incoming.isRatingFinalized !== true
        ) {
          return false;
        }

        if (incoming.version < previous.version) {
          return false;
        }

        if (
          incoming.player.actionVersion
            < previous.player.actionVersion
        ) {
          return false;
        }

        if (
          this.terminal()
          && incoming.status !== previous.status
        ) {
          return false;
        }
      }
    }

    const terminal =
      incoming.status === BattleMatchStatus.Completed
      || incoming.status === BattleMatchStatus.Cancelled;

    this.internalState.update(state => ({
      ...state,
      session: incoming,
      ticket: null,
      queueStatus: BattleQueueStatus.Matched,
    }));

    this.queueResource.reset();
    this.scope.invalidate('battle.queue.merge');

    if (
      terminal
      && (
        previous?.matchId !== incoming.matchId
        || previous.status !== incoming.status
        || (
          previous.isRatingFinalized !== true
          && incoming.isRatingFinalized === true
        )
      )
    ) {
      this.profile.reset();
      this.history.reset();

      void this.loadProfile();
      void this.loadHistory();
    }

    return true;
  }

  private refreshInvitations(): void {
    this.invitation.reset();
    this.incomingInvitations.reset();
    this.outgoingInvitations.reset();

    void this.loadIncomingInvitations();
    void this.loadOutgoingInvitations();
  }

  private recoverAfterAction(matchId?: string): void {
    const generation = this.scope.generation();
    const revision = this.scope.revision();

    queueMicrotask(() => {
      if (
        generation !== this.scope.generation()
        || revision !== this.scope.revision()
        || !this.scope.authenticated()
      ) {
        return;
      }

      if (matchId) {
        void this.loadMatch(matchId);
      } else {
        void this.recoverActiveMatch();
      }
    });
  }

  private ensureMatch(
    expected: string,
    response: BattleSessionResponse,
  ): void {
    if (response.matchId !== expected) {
      throw new ApiError(
        'invalidResponse',
        null,
        'BATTLE_MATCH_ID_MISMATCH',
      );
    }
  }

  private ensureInvitation(
    expected: string,
    response: BattleInvitationDto,
  ): void {
    if (response.invitationId !== expected) {
      throw new ApiError(
        'invalidResponse',
        null,
        'BATTLE_INVITATION_ID_MISMATCH',
      );
    }
  }

  private validDuration(value: number): boolean {
    return value === 180 || value === 300;
  }

  private prepare(): void {
    this.scope.synchronize();

    if (!this.isCurrentOwner()) {
      this.clearDeferredEvents();
      this.internalState.set(this.initialState());
    }

    this.restoreStoredPending();
  }

  private storageOwner(): string | null {
    const userId = this.auth.userId();

    if (!this.scope.authenticated() || userId === null) {
      return null;
    }

    return `user:${userId}:${this.clientId.getClientId()}`;
  }

  private restoreStoredPending(): void {
    if (
      !this.isCurrentOwner()
      || this.internalState().pending
      || this.busy()
    ) {
      return;
    }

    const owner = this.storageOwner();

    if (!owner) {
      return;
    }

    const record = this.pendingStorage.load(owner);

    if (!record) {
      return;
    }

    if (record.operationId !== record.payload.operationId) {
      this.pendingStorage.clear(owner, record.operationId);
      return;
    }

    this.internalState.update(state => ({
      ...state,
      pending: {
        matchId: record.resourceId,
        request: record.payload,
      },
    }));
  }

  private persistPending(
    pending: PendingBattleAction,
  ): boolean {
    const owner = this.storageOwner();

    if (!owner) {
      return false;
    }

    const existing = this.pendingStorage.load(owner);

    if (
      existing
      && (
        existing.operationId !== pending.request.operationId
        || existing.resourceId !== pending.matchId
      )
    ) {
      return false;
    }

    return this.pendingStorage.save(
      owner,
      pending.matchId,
      pending.request.operationId,
      pending.request,
    );
  }

  private clearPersistedPending(
    pending: PendingBattleAction,
  ): boolean {
    const owner = this.storageOwner();

    return owner !== null
      && this.pendingStorage.clear(
        owner,
        pending.request.operationId,
      );
  }

  private isCurrentOwner(): boolean {
    const state = this.internalState();

    return this.scope.isCurrentOwner()
      && state.generation === this.scope.generation()
      && state.revision === this.scope.revision();
  }

  private initialState(): BattleState {
    return {
      generation: this.scope.generation(),
      revision: this.scope.revision(),
      session: null,
      ticket: null,
      queueStatus: null,
      pending: null,
    };
  }
}
