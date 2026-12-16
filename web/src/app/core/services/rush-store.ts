import { createOperationId } from './operation-id';
import {
  computed,
  inject,
  Injectable,
} from '@angular/core';

import { RushApi } from './rush-api';
import { ClientId } from './client-id';

import { FeatureStoreScope } from './feature-store-scope';
import { FeatureResource } from './feature-resource';
import { GameSessionResource } from './game-session-resource';

import { isUciMove, isRecord, isGuid, isNonNegativeInteger, isPositiveInteger } from '../models/feature-validation';

import type {
  RushDuration,
  RushMoveRequest,
  RushSessionResponse,
  RushLeaderboardRequest,
  RushLeaderboardResponse,
  RushStatsResponse,
  RushHistoryRequest,
  RushHistoryResponse,
} from '../models/rush';

@Injectable({ providedIn: 'root' })
export class RushStore {
  private readonly api = inject(RushApi);
  private readonly clientId = inject(ClientId);

  private readonly scope = new FeatureStoreScope();

  private readonly game =
    new GameSessionResource<
      RushSessionResponse,
      RushMoveRequest
    >(
      this.scope,
      'rush.game',
      'rush',
      (value): value is RushMoveRequest =>
        isRecord(value) &&
        isGuid(value['operationId']) &&
        isNonNegativeInteger(value['version']) &&
        isPositiveInteger(value['puzzleId']) &&
        isUciMove(value['move']),
    );

  readonly leaderboard =
    new FeatureResource<RushLeaderboardResponse>(
      this.scope,
      'rush.leaderboard',
    );

  readonly stats =
    new FeatureResource<RushStatsResponse>(
      this.scope,
      'rush.stats',
    );

  readonly history =
    new FeatureResource<RushHistoryResponse>(
      this.scope,
      'rush.history',
    );

  readonly state = this.game.state;
  readonly session = this.game.session;
  readonly phase = this.game.phase;
  readonly busy = this.game.busy;
  readonly error = this.game.error;
  readonly pending = this.game.pending;
  readonly canRetry = this.game.canRetry;

  readonly puzzle = computed(() =>
    this.session()?.puzzle ?? null,
  );

  readonly score = computed(() =>
    this.session()?.score ?? 0,
  );

  readonly wrongMoves = computed(() =>
    this.session()?.wrongMoves ?? 0,
  );

  readonly deadlineUtc = computed(() =>
    this.session()?.deadlineUtc ?? null,
  );

  readonly maximumWrongMoves = computed(() =>
    this.session()?.maximumWrongMoves ?? null,
  );

  readonly canMove = computed(() =>
    !this.busy()
    && !this.pending()
    && this.session()?.status === 1
    && this.puzzle() !== null,
  );

  start(durationSeconds: RushDuration = 180) {
    return this.game.start(() =>
      this.api.start(
        { durationSeconds },
        this.clientId.getClientId(),
      ),
    );
  }

  pendingSessionId() {
    return this.game.pendingSessionId();
  }

  discardMissing(sessionId: string) {
    return this.game.discardMissing(sessionId, 'RUSH_SESSION_NOT_FOUND');
  }

  abandon() {
    const session = this.session();
    if (session?.status !== 1 || this.busy()) return Promise.resolve(null);
    return this.game.recover(
      session.sessionId,
      () => this.api.abandon(session.sessionId, this.clientId.getClientId()),
      response => response.status !== 1,
    );
  }

  recover(sessionId: string) {
    return this.game.recover(
      sessionId,
      () => this.api.getSession(
        sessionId,
        this.clientId.getClientId(),
      ),
      response => response.status !== 1,
    );
  }

  submitMove(move: string) {
    const session = this.session();
    const puzzle = this.puzzle();

    if (
      !session
      || !puzzle
      || !this.canMove()
      || !isUciMove(move)
    ) {
      return Promise.resolve(null);
    }

    const operation: RushMoveRequest = {
      operationId: createOperationId(),
      version: session.version,
      puzzleId: puzzle.puzzleId,
      move,
    };

    return this.game.submit(
      operation,
      (sessionId, request) =>
        this.api.submitMove(
          sessionId,
          request,
          this.clientId.getClientId(),
        ),
    );
  }

  async restorePendingOperation() {
    const sessionId = this.game.pendingSessionId();
    const pending = this.pending();

    if (!sessionId || !pending || this.busy()) {
      return null;
    }

    const context = this.scope.captureContext();
    const operationId = pending.request.operationId;

    const recovered = await this.recover(sessionId);

    if (!this.scope.isContextCurrent(context)) {
      return null;
    }

    const current = this.pending();

    if (!current) {
      return recovered;
    }

    if (
      current.sessionId !== sessionId
      || current.request.operationId !== operationId
    ) {
      return null;
    }

    if (!recovered) {
      return null;
    }

    return this.retryPending();
  }
  retryPending() {
    return this.game.retry(
      (sessionId, request) =>
        this.api.submitMove(
          sessionId,
          request,
          this.clientId.getClientId(),
        ),
    );
  }

  loadLeaderboard(
    request: RushLeaderboardRequest = {},
    preserveData = false,
  ) {
    return this.leaderboard.load(
      () => this.api.getLeaderboard(request),
      { preserveData },
    );
  }

  loadStats(durationSeconds: RushDuration = 180) {
    return this.stats.load(
      () => this.api.getStats(durationSeconds),
    );
  }

  loadHistory(request: RushHistoryRequest = {}) {
    return this.history.load(
      () => this.api.getHistory(request),
    );
  }

  resetGame(): boolean {
    return this.game.reset();
  }
}
