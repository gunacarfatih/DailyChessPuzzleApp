import {
  computed,
  DestroyRef,
  effect,
  inject,
  signal,
  untracked,
} from '@angular/core';

import {
  HubConnection,
  HubConnectionBuilder,
  HubConnectionState,
  LogLevel,
} from '@microsoft/signalr';

import { Subject } from 'rxjs';

import { environment } from '../../../environments/environment';

import {
  createSignalRConnectionState,
  SignalRConnectionOptions,
  SignalRConnectionState,
} from '../models/signalr-state';

import { AuthSessionStore } from './auth-session-store';
import { SignalRTokenProvider } from './signalr-token-provider';

type EventHandler = (...args: unknown[]) => void;

export class ManagedSignalRConnection {
  private readonly auth = inject(AuthSessionStore);
  private readonly tokens = inject(SignalRTokenProvider);
  private readonly destroyRef = inject(DestroyRef);

  private readonly internalState =
    signal<SignalRConnectionState>(
      createSignalRConnectionState(),
    );

  private readonly restoredSubject = new Subject<void>();

  private readonly handlers =
    new Map<string, Set<EventHandler>>();

  private connection: HubConnection | null = null;

  private queue: Promise<unknown> = Promise.resolve();

  private closing: Promise<void> = Promise.resolve();

  private connectOperation: {
    revision: number;
    promise: Promise<boolean>;
  } | null = null;

  private transportEpoch = 0;

  private readonly suppliedTokens =
    new WeakMap<HubConnection, string>();

  private lastAuthRecoveryAt = 0;

  private retryTimer: ReturnType<typeof setTimeout> | null =
    null;

  private desired = false;
  private destroyed = false;
  private revision = 0;

  private ownerGeneration = this.auth.generation();

  readonly state = computed(() => {
    if (
      this.options.authenticated &&
      this.ownerGeneration !== this.auth.generation()
    ) {
      return createSignalRConnectionState();
    }

    return this.internalState();
  });

  readonly connected = computed(
    () => this.state().phase === 'connected',
  );

  readonly restored$ = this.restoredSubject.asObservable();

  constructor(
    private readonly options: SignalRConnectionOptions,
  ) {
    effect(() => {
      const generation = this.auth.generation();
      const authenticated = this.auth.isAuthenticated();

      untracked(() => {
        if (!this.options.authenticated) {
          return;
        }

        if (
          generation !== this.ownerGeneration ||
          !authenticated
        ) {
          this.ownerGeneration = generation;
          this.lastAuthRecoveryAt = 0;

          void this.disconnect();
        }
      });
    });

    this.destroyRef.onDestroy(() => {
      this.destroyed = true;
      this.handlers.clear();
      this.restoredSubject.complete();

      void this.disconnect();
    });
  }

  connect(): Promise<boolean> {
    if (
      this.destroyed ||
      (
        this.options.authenticated &&
        !this.auth.isAuthenticated()
      )
    ) {
      return Promise.resolve(false);
    }

    if (
      this.options.authenticated &&
      this.ownerGeneration !== this.auth.generation()
    ) {
      void this.disconnect();
      this.ownerGeneration = this.auth.generation();
      this.lastAuthRecoveryAt = 0;
    }

    this.desired = true;

    const revision = this.revision;

    if (
      this.connection?.state ===
      HubConnectionState.Connected
    ) {
      return Promise.resolve(true);
    }

    if (
      this.connectOperation?.revision === revision
    ) {
      return this.connectOperation.promise;
    }

    if (
      this.retryTimer !== null ||
      this.connection?.state ===
        HubConnectionState.Reconnecting
    ) {
      return Promise.resolve(false);
    }

    const promise = this.enqueue(
      () => this.start(revision),
    ).finally(() => {
      if (
        this.connectOperation?.promise === promise
      ) {
        this.connectOperation = null;
      }
    });

    this.connectOperation = {
      revision,
      promise,
    };

    return promise;
  }

  disconnect(): Promise<void> {
    this.desired = false;
    this.revision++;
    this.transportEpoch++;

    this.connectOperation = null;

    this.cancelRetry();

    const connection = this.connection;
    this.connection = null;

    this.internalState.set(
      createSignalRConnectionState(),
    );

    // Invalidate immediately, but retain the shutdown
    // barrier before a replacement connection starts.
    const previousClosing = this.closing;
    const currentClosing = this.stop(connection);

    this.closing = Promise.all([
      previousClosing,
      currentClosing,
    ]).then(() => undefined);

    return this.closing;
  }

  on(
    event: string,
    handler: EventHandler,
  ): () => void {
    const name = event.trim().toLowerCase();

    if (!name) {
      throw new Error('SIGNALR_EVENT_REQUIRED');
    }

    let handlers = this.handlers.get(name);

    if (!handlers) {
      handlers = new Set<EventHandler>();
      this.handlers.set(name, handlers);

      const connection = this.connection;

      if (connection) {
        this.bindEvent(
          connection,
          name,
          this.revision,
          this.ownerGeneration,
        );
      }
    }

    handlers.add(handler);

    return () => {
      const current = this.handlers.get(name);

      current?.delete(handler);

      if (current?.size === 0) {
        this.handlers.delete(name);
        this.connection?.off(name);
      }
    };
  }

  async invoke<T>(
    method: string,
    ...args: unknown[]
  ): Promise<T> {
    const connection = this.connection;
    const revision = this.revision;
    const generation = this.ownerGeneration;
    const transportEpoch = this.transportEpoch;

    if (
      !connection ||
      !this.isCurrent(connection, revision, generation) ||
      connection.state !== HubConnectionState.Connected
    ) {
      throw new Error('SIGNALR_NOT_CONNECTED');
    }

    const result = await connection.invoke<T>(
      method,
      ...args,
    );

    if (
      !this.isCurrent(connection, revision, generation) ||
      transportEpoch !== this.transportEpoch ||
      connection.state !== HubConnectionState.Connected
    ) {
      throw new Error('SIGNALR_CONNECTION_CHANGED');
    }

    return result;
  }

  private async start(
    revision: number,
  ): Promise<boolean> {
    if (
      !this.desired ||
      this.destroyed ||
      revision !== this.revision
    ) {
      return false;
    }

    const generation = this.ownerGeneration;

    if (
      this.options.authenticated &&
      (
        !this.auth.isAuthenticated() ||
        generation !== this.auth.generation()
      )
    ) {
      return false;
    }

    if (
      this.connection?.state ===
      HubConnectionState.Connected
    ) {
      return true;
    }

    if (
      this.connection?.state ===
      HubConnectionState.Reconnecting
    ) {
      return false;
    }

    this.cancelRetry();

    const previous = this.connection;
    this.connection = null;

    await this.stop(previous);
    await this.closing;

    if (
      !this.desired ||
      this.destroyed ||
      revision !== this.revision
    ) {
      return false;
    }

    if (
      this.options.authenticated &&
      generation !== this.auth.generation()
    ) {
      return false;
    }

    let connection: HubConnection | null = null;

    try {
      connection = this.createConnection(
        generation,
        revision,
      );

      this.connection = connection;
      this.transportEpoch++;

      this.configureConnection(
        connection,
        revision,
        generation,
      );

      this.internalState.set({
        phase: 'connecting',
        error: null,
      });

      await connection.start();

      if (
        !this.isCurrent(connection, revision, generation)
      ) {
        await this.stop(connection);
        return false;
      }

      this.internalState.set({
        phase: 'connected',
        error: null,
      });

      this.restoredSubject.next();

      return true;
    } catch (error: unknown) {
      if (
        connection &&
        this.options.authenticated &&
        this.isCurrent(
          connection,
          revision,
          generation,
        ) &&
        this.isUnauthorized(error)
      ) {
        await this.recoverRejectedToken(
          connection,
          revision,
          generation,
        );
      }

      if (
        this.desired &&
        !this.destroyed &&
        revision === this.revision &&
        (
          !this.options.authenticated ||
          generation === this.auth.generation()
        )
      ) {
        this.connection = null;

        this.internalState.set({
          phase: 'error',
          error: 'SIGNALR_CONNECTION_FAILED',
        });

        this.scheduleRetry(revision);
      }

      await this.stop(connection);

      return false;
    }
  }

  private createConnection(
    generation: number,
    revision: number,
  ): HubConnection {
    const base =
      environment.apiBaseUrl || window.location.origin;

    const url = new URL(
      this.options.endpoint,
      base,
    ).toString();

    const builder = new HubConnectionBuilder();

    let tokenConnection: HubConnection | null = null;

    if (this.options.authenticated) {
      builder.withUrl(url, {
        withCredentials: false,
        accessTokenFactory: async () => {
          const connection = tokenConnection;

          if (
            !connection ||
            !this.isCurrent(
              connection,
              revision,
              generation,
            )
          ) {
            throw new Error('SIGNALR_CONNECTION_CHANGED');
          }

          const token = await this.tokens.getToken(
            generation,
          );

          if (
            !this.isCurrent(
              connection,
              revision,
              generation,
            )
          ) {
            throw new Error('SIGNALR_CONNECTION_CHANGED');
          }

          this.suppliedTokens.set(connection, token);

          return token;
        },
      });
    } else {
      builder.withUrl(url, {
        withCredentials: false,
      });
    }

    const connection = builder
      .withAutomaticReconnect([
        0,
        2000,
        5000,
        10000,
        30000,
      ])
      .configureLogging(LogLevel.None)
      .build();

    tokenConnection = connection;

    connection.serverTimeoutInMilliseconds = 30000;
    connection.keepAliveIntervalInMilliseconds = 10000;

    return connection;
  }

  private configureConnection(
    connection: HubConnection,
    revision: number,
    generation: number,
  ): void {
    for (const name of this.handlers.keys()) {
      this.bindEvent(
        connection,
        name,
        revision,
        generation,
      );
    }

    connection.onreconnecting(() => {
      if (
        !this.isCurrent(connection, revision, generation)
      ) {
        return;
      }

      this.transportEpoch++;

      this.internalState.set({
        phase: 'reconnecting',
        error: null,
      });
    });

    connection.onreconnected(() => {
      if (
        !this.isCurrent(connection, revision, generation)
      ) {
        return;
      }

      this.internalState.set({
        phase: 'connected',
        error: null,
      });

      this.restoredSubject.next();
    });

    connection.onclose(error => {
      if (
        !this.isCurrent(connection, revision, generation)
      ) {
        return;
      }

      if (
        this.options.authenticated &&
        this.isUnauthorized(error)
      ) {
        void this.recoverRejectedToken(
          connection,
          revision,
          generation,
        );
      }

      this.connection = null;
      this.transportEpoch++;

      this.internalState.set(
        createSignalRConnectionState(),
      );

      this.scheduleRetry(revision);
    });
  }

  private bindEvent(
    connection: HubConnection,
    name: string,
    revision: number,
    generation: number,
  ): void {
    connection.on(name, (...args: unknown[]) => {
      if (
        !this.isCurrent(connection, revision, generation)
      ) {
        return;
      }

      const handlers = this.handlers.get(name);

      if (!handlers) {
        return;
      }

      for (const handler of [...handlers]) {
        if (
          !this.isCurrent(connection, revision, generation)
        ) {
          return;
        }

        try {
          handler(...args);
        } catch {
          // A consumer must not interrupt the hub.
        }
      }
    });
  }

  private isCurrent(
    connection: HubConnection,
    revision: number,
    generation: number,
  ): boolean {
    return (
      !this.destroyed &&
      this.desired &&
      this.connection === connection &&
      revision === this.revision &&
      (
        !this.options.authenticated ||
        (
          this.auth.isAuthenticated() &&
          generation === this.auth.generation()
        )
      )
    );
  }

  private isUnauthorized(error: unknown): boolean {
    if (
      typeof error !== 'object' ||
      error === null
    ) {
      return false;
    }

    const failure = error as {
      statusCode?: unknown;
      status?: unknown;
      message?: unknown;
    };

    if (
      failure.statusCode === 401 ||
      failure.status === 401
    ) {
      return true;
    }

    return (
      typeof failure.message === 'string' &&
      /\bstatus code\s*['"]?401\b/i.test(
        failure.message,
      )
    );
  }

  private async recoverRejectedToken(
    connection: HubConnection,
    revision: number,
    generation: number,
  ): Promise<void> {
    if (
      !this.isCurrent(
        connection,
        revision,
        generation,
      )
    ) {
      return;
    }

    const rejectedToken =
      this.suppliedTokens.get(connection);

    const now = Date.now();

    if (
      !rejectedToken ||
      (
        this.lastAuthRecoveryAt !== 0 &&
        now - this.lastAuthRecoveryAt < 60000
      )
    ) {
      return;
    }

    this.lastAuthRecoveryAt = now;

    try {
      await this.tokens.refreshRejectedToken(
        generation,
        rejectedToken,
      );
    } catch {
      // TokenRefresh owns authentication expiration.
      // The connection must not clear a newer session.
    }
  }

  private scheduleRetry(revision: number): void {
    if (
      this.destroyed ||
      !this.desired ||
      this.retryTimer !== null ||
      revision !== this.revision
    ) {
      return;
    }

    this.retryTimer = setTimeout(() => {
      this.retryTimer = null;

      if (
        this.desired &&
        !this.destroyed &&
        revision === this.revision
      ) {
        void this.connect();
      }
    }, 15000);
  }

  private cancelRetry(): void {
    if (this.retryTimer !== null) {
      clearTimeout(this.retryTimer);
      this.retryTimer = null;
    }
  }

  private async stop(
    connection: HubConnection | null,
  ): Promise<void> {
    if (!connection) {
      return;
    }

    try {
      await connection.stop();
    } catch {
      // The connection is already invalidated locally.
    }
  }

  private enqueue<T>(
    operation: () => Promise<T>,
  ): Promise<T> {
    const next = this.queue.then(
      operation,
      operation,
    );

    this.queue = next.catch(() => undefined);

    return next;
  }
}
