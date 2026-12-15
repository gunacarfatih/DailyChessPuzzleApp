import { createOperationId } from './operation-id';
import {
  computed,
  inject,
  Injectable,
} from '@angular/core';

import { PracticeApi } from './practice-api';
import { ClientId } from './client-id';

import { FeatureStoreScope } from './feature-store-scope';
import { FeatureResource } from './feature-resource';
import { GameSessionResource } from './game-session-resource';

import { isUciMove, isRecord, isGuid, isNonNegativeInteger, isPositiveInteger, isInteger } from '../models/feature-validation';

import type {
  PracticeActionRequest,
  PracticeActionType,
  PracticeStartRequest,
  PracticeSessionResponse,
  PracticeStatsResponse,
  PracticeThemeStatsResponse,
  PracticeThemeInsightsResponse,
  PracticeHistoryRequest,
  PracticeHistoryResponse,
} from '../models/practice';

@Injectable({ providedIn: 'root' })
export class PracticeStore {
  private readonly api = inject(PracticeApi);
  private readonly clientId = inject(ClientId);

  private readonly scope = new FeatureStoreScope();

  private readonly game =
    new GameSessionResource<
      PracticeSessionResponse,
      PracticeActionRequest
    >(
      this.scope,
      'practice.game',
      'practice',
      (value): value is PracticeActionRequest =>
        isRecord(value) &&
        isGuid(value['operationId']) &&
        isNonNegativeInteger(value['version']) &&
        isPositiveInteger(value['puzzleId']) &&
        isInteger(value['action']) &&
        (
          value['move'] === null ||
          isUciMove(value['move'])
        ),
    );

  readonly themes =
    new FeatureResource<string[]>(
      this.scope,
      'practice.themes',
    );

  readonly stats =
    new FeatureResource<PracticeStatsResponse>(
      this.scope,
      'practice.stats',
    );

  readonly themeStats =
    new FeatureResource<PracticeThemeStatsResponse[]>(
      this.scope,
      'practice.themeStats',
    );

  readonly insights =
    new FeatureResource<PracticeThemeInsightsResponse>(
      this.scope,
      'practice.insights',
    );

  readonly history =
    new FeatureResource<PracticeHistoryResponse>(
      this.scope,
      'practice.history',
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

  readonly solvedCount = computed(() =>
    this.session()?.solvedCount ?? 0,
  );

  readonly perfectCount = computed(() =>
    this.session()?.perfectCount ?? 0,
  );

  readonly skippedCount = computed(() =>
    this.session()?.skippedCount ?? 0,
  );

  readonly revealedCount = computed(() =>
    this.session()?.revealedCount ?? 0,
  );

  readonly hintMove = computed(() =>
    this.session()?.hintMove ?? null,
  );

  readonly solution = computed(() =>
    this.session()?.solution ?? null,
  );

  readonly canAct = computed(() =>
    !this.busy()
    && !this.pending()
    && this.puzzle() !== null,
  );

  start(request: PracticeStartRequest) {
    const themes = [
      ...new Set(
        request.themes
          .map(theme => theme.trim())
          .filter(Boolean),
      ),
    ];

    if (themes.length > 10) {
      return Promise.resolve(null);
    }

    return this.game.start(() =>
      this.api.start(
        {
          difficulty: request.difficulty,
          themes,
        },
        this.clientId.getClientId(),
      ),
    );
  }

  recover(sessionId: string) {
    return this.game.recover(
      sessionId,
      () => this.api.getSession(
        sessionId,
        this.clientId.getClientId(),
      ),
    );
  }

  applyAction(
    action: PracticeActionType,
    move?: string | null,
  ) {
    const session = this.session();
    const puzzle = this.puzzle();

    if (
      !session
      || !puzzle
      || !this.canAct()
      || (move != null && !isUciMove(move))
    ) {
      return Promise.resolve(null);
    }

    const operation: PracticeActionRequest = {
      operationId: createOperationId(),
      version: session.version,
      puzzleId: puzzle.puzzleId,
      action,
      move: move ?? null,
    };

    return this.game.submit(
      operation,
      (sessionId, request) =>
        this.api.applyAction(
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
        this.api.applyAction(
          sessionId,
          request,
          this.clientId.getClientId(),
        ),
    );
  }

  loadThemes() {
    return this.themes.load(
      () => this.api.getThemes(),
    );
  }

  loadStats() {
    return this.stats.load(
      () => this.api.getStats(),
    );
  }

  loadThemeStats() {
    return this.themeStats.load(
      () => this.api.getThemeStats(),
    );
  }

  loadInsights() {
    return this.insights.load(
      () => this.api.getInsights(),
    );
  }

  loadHistory(request: PracticeHistoryRequest = {}) {
    return this.history.load(
      () => this.api.getHistory(request),
    );
  }

  resetGame(): boolean {
    return this.game.reset();
  }
}
