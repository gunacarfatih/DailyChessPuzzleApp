import { AuthSessionStore } from './auth-session-store';
import { ClientId } from './client-id';
import {
  PendingOperationStorage,
  PendingOperationModule,
} from './pending-operation-storage';
import {
  computed,
  DestroyRef,
  effect,
  inject,
  signal,
  untracked,
} from '@angular/core';

import { firstValueFrom, Observable } from 'rxjs';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';

import { ApiError } from '../models/api-error';

import {
  createGameSessionState,
  GameSessionPhase,
  GameSessionState,
  VersionedGameSession,
  VersionedGameOperation,
} from '../models/game-session-state';

import { FeatureStoreScope } from './feature-store-scope';

export class GameSessionResource<
  TSession extends VersionedGameSession,
  TOperation extends VersionedGameOperation
> {
  private readonly destroyRef = inject(DestroyRef);
  private readonly auth = inject(AuthSessionStore);
  private readonly clientId = inject(ClientId);

  private readonly storage: PendingOperationStorage<TOperation>;

  private storageOwner(): string {
    const clientId = this.clientId.getClientId();
    const userId = this.auth.userId();

    return userId === null
      ? `guest:${clientId}`
      : `user:${userId}:${clientId}`;
  }

  private restorePending(): void {
    if (this.internalState().pending) {
      return;
    }

    const owner = this.storageOwner();
    const record = this.storage.load(owner);

    if (!record) {
      return;
    }

    if (record.operationId !== record.payload.operationId) {
      this.storage.clear(owner, record.operationId);
      return;
    }

    this.internalState.update(state => ({
      ...state,
      pending: {
        sessionId: record.resourceId,
        request: record.payload,
      },
    }));
  }

  private clearStoredPending(): boolean {
    const pending = this.internalState().pending;

    if (!pending) {
      return true;
    }

    return this.storage.clear(
      this.storageOwner(),
      pending.request.operationId,
    );
  }

  pendingSessionId(): string | null {
    this.prepare();
    return this.pending()?.sessionId ?? null;
  }

  private readonly internalState =
    signal<GameSessionState<TSession, TOperation>>(
      createGameSessionState<TSession, TOperation>(),
    );

  private readonly ownerGeneration;
  private readonly ownerRevision;

  readonly state = computed(() =>
    this.isCurrentOwner()
      ? this.internalState()
      : createGameSessionState<TSession, TOperation>(),
  );

  readonly session = computed(() => this.state().session);
  readonly phase = computed(() => this.state().phase);
  readonly error = computed(() => this.state().error);
  readonly pending = computed(() => this.state().pending);

  readonly busy = computed(() =>
    this.phase() === 'starting'
    || this.phase() === 'recovering'
    || this.phase() === 'submitting',
  );

  readonly canRetry = computed(() =>
    !this.busy() && this.pending() !== null,
  );

  constructor(
    private readonly scope: FeatureStoreScope,
    private readonly key: string,
    module: PendingOperationModule,
    validateOperation: (value: unknown) => value is TOperation,
  ) {
    this.storage = new PendingOperationStorage(
      module,
      validateOperation,
    );
    this.ownerGeneration = signal(scope.generation());
    this.ownerRevision = signal(scope.revision());

    effect(() => {
      this.scope.generation();
      this.scope.revision();

      untracked(() => this.synchronizeOwner());
    });
  }

  async start(
    request: () => Observable<TSession>,
  ): Promise<TSession | null> {
    this.prepare();

    if (this.busy() || this.pending()) {
      return null;
    }

    return this.execute(
      'starting',
      request,
      null,
      null,
    );
  }

  async recover(
    sessionId: string,
    request: () => Observable<TSession>,
    terminal?: (response: TSession) => boolean,
  ): Promise<TSession | null> {
    this.prepare();

    if (this.busy()) {
      return null;
    }

    const pending = this.pending();

    if (pending && pending.sessionId !== sessionId) {
      return null;
    }

    const current = this.session();

    return this.execute(
      'recovering',
      request,
      sessionId,
      current?.sessionId === sessionId
        ? current.version
        : pending?.request.version ?? null,
      terminal,
    );
  }

  async submit(
    operation: TOperation,
    request: (
      sessionId: string,
      operation: TOperation,
    ) => Observable<TSession>,
  ): Promise<TSession | null> {
    this.prepare();

    const current = this.session();

    if (
      !current
      || this.busy()
      || this.pending()
      || current.version !== operation.version
    ) {
      return null;
    }

    if (!this.storage.save(
      this.storageOwner(),
      current.sessionId,
      operation.operationId,
      operation,
    )) {
      this.internalState.update(state => ({
        ...state,
        phase: 'error',
        error: new ApiError(
          'unknown',
          null,
          'PENDING_OPERATION_STORAGE_FAILED',
        ),
      }));

      return null;
    }

    this.internalState.update(state => ({
      ...state,
      pending: {
        sessionId: current.sessionId,
        request: operation,
      },
    }));

    return this.execute(
      'submitting',
      () => request(current.sessionId, operation),
      current.sessionId,
      current.version,
    );
  }

  async retry(
    request: (
      sessionId: string,
      operation: TOperation,
    ) => Observable<TSession>,
  ): Promise<TSession | null> {
    this.prepare();

    const pending = this.pending();

    if (!pending || this.busy()) {
      return null;
    }

    const owner = this.storageOwner();
    const stored = this.storage.load(owner);

    if (
      stored
      && (
        stored.operationId !== pending.request.operationId
        || stored.resourceId !== pending.sessionId
      )
    ) {
      this.internalState.update(state => ({
        ...state,
        phase: 'error',
        error: new ApiError(
          'unknown',
          null,
          'PENDING_OPERATION_CONFLICT',
        ),
      }));

      return null;
    }

    if (!this.storage.save(
      owner,
      pending.sessionId,
      pending.request.operationId,
      pending.request,
    )) {
      this.internalState.update(state => ({
        ...state,
        phase: 'error',
        error: new ApiError(
          'unknown',
          null,
          'PENDING_OPERATION_STORAGE_FAILED',
        ),
      }));

      return null;
    }

    return this.execute(
      'submitting',
      () => request(
        pending.sessionId,
        pending.request,
      ),
      pending.sessionId,
      pending.request.version,
    );
  }

  discardMissing(sessionId: string, code: string): boolean {
    const error = this.error();
    if (this.busy() || error?.status !== 404 || error.errorCode !== code ||
        (this.pending() && this.pending()?.sessionId !== sessionId) ||
        (this.session() && this.session()?.sessionId !== sessionId) ||
        !this.clearStoredPending()) {
      return false;
    }
    this.internalState.set(createGameSessionState<TSession, TOperation>());
    return true;
  }

  reset(): boolean {
    this.prepare();

    if (this.busy() || this.pending()) {
      return false;
    }

    this.scope.invalidate(this.key);

    this.internalState.set(
      createGameSessionState<TSession, TOperation>(),
    );

    return true;
  }

  private async execute(
    phase: GameSessionPhase,
    request: () => Observable<TSession>,
    expectedSessionId: string | null,
    minimumVersion: number | null,
    terminal?: (response: TSession) => boolean,
  ): Promise<TSession | null> {
    const token = this.scope.tryBeginExclusive(this.key);

    if (!token) {
      return null;
    }

    this.internalState.update(state => ({
      ...state,
      phase,
      error: null,
    }));

    try {
      const response = await firstValueFrom(
        request().pipe(
          takeUntilDestroyed(this.destroyRef),
        ),
      );

      if (!this.scope.isCurrent(token)) {
        return null;
      }

      if (
        expectedSessionId !== null
        && response.sessionId !== expectedSessionId
      ) {
        throw new ApiError(
          'invalidResponse',
          null,
          'GAME_SESSION_MISMATCH',
        );
      }

      if (
        minimumVersion !== null
        && response.version < minimumVersion
      ) {
        throw new ApiError(
          'invalidResponse',
          null,
          'STALE_GAME_SESSION_VERSION',
        );
      }


      const current = this.internalState().session;
      const pendingOperation = this.internalState().pending;

      const latestSession =
        current?.sessionId === response.sessionId &&
        current.version > response.version
          ? current
          : response;

      const settled = phase === 'submitting' || terminal?.(latestSession) === true;
      if (
        settled
        && !this.clearStoredPending()
      ) {
        this.internalState.update(state => ({
          ...state,
          session: latestSession,
          phase: 'error',
          error: new ApiError(
            'unknown',
            null,
            'PENDING_OPERATION_CLEAR_FAILED',
          ),
        }));

        return latestSession;
      }

      this.internalState.set({
        session: latestSession,
        phase: 'ready',
        pending: settled ? null : pendingOperation,
        error: null,
      });

      return latestSession;
    } catch (error: unknown) {
      if (this.scope.isCurrent(token)) {
        this.internalState.update(state => ({
          ...state,
          phase: 'error',
          error: ApiError.fromUnknown(error),
        }));
      }

      return null;
    } finally {
      this.scope.finish(token);
    }
  }

  private prepare(): void {
    this.scope.synchronize();
    this.synchronizeOwner();
    this.restorePending();
  }

  private isCurrentOwner(): boolean {
    return this.scope.isCurrentOwner()
      && this.ownerGeneration() === this.scope.generation()
      && this.ownerRevision() === this.scope.revision();
  }

  private synchronizeOwner(): void {
    if (!this.isCurrentOwner()) {
      this.internalState.set(
        createGameSessionState<TSession, TOperation>(),
      );

      this.ownerGeneration.set(this.scope.generation());
      this.ownerRevision.set(this.scope.revision());
    }
  }
}
