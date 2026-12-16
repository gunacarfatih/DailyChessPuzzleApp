import { Injectable, inject } from '@angular/core';

import { FeatureApi } from './feature-api';
import { ApiEndpoints } from '../constants/api-endpoints';
import { isGuid } from '../models/feature-validation';

import {
  isRushSessionResponse,
} from '../models/game-response-validation';

import {
  isRushLeaderboardResponse,
  isRushStatsResponse,
  isRushHistoryResponse,
} from '../models/rush-response-validation';

import type {
  RushSessionResponse,
  RushDuration,
  RushStartRequest,
  RushMoveRequest,
  RushLeaderboardRequest,
  RushHistoryRequest,
} from '../models/rush';

@Injectable({ providedIn: 'root' })
export class RushApi {
  private readonly api = inject(FeatureApi);
  private readonly endpoints = ApiEndpoints.rush;

  start(
    request: RushStartRequest,
    clientId?: string,
  ) {
    return this.api.post(
      this.endpoints.start,
      request,
      isRushSessionResponse,
      { clientId },
      { allowAnonymous: true },
    );
  }

  getSession(
    sessionId: string,
    clientId?: string,
  ) {
    this.requireSessionId(sessionId);

    return this.api.get(
      this.endpoints.session(sessionId),
      isRushSessionResponse,
      { clientId },
      { allowAnonymous: true },
    );
  }

  abandon(sessionId: string, clientId?: string) {
    this.requireSessionId(sessionId);
    return this.api.post(
      this.endpoints.session(sessionId) + '/abandon',
      {},
      (value): value is RushSessionResponse =>
        isRushSessionResponse(value) && [2, 3, 4, 5].includes(Number(value.status)),
      { clientId },
      { allowAnonymous: true },
    );
  }

  submitMove(
    sessionId: string,
    request: RushMoveRequest,
    clientId?: string,
  ) {
    this.requireSessionId(sessionId);

    return this.api.post(
      this.endpoints.move(sessionId),
      request,
      isRushSessionResponse,
      { clientId },
      { allowAnonymous: true },
    );
  }

  getLeaderboard(
    request: RushLeaderboardRequest = {},
  ) {
    return this.api.get(
      this.endpoints.leaderboard,
      isRushLeaderboardResponse,
      {
        durationSeconds: request.durationSeconds ?? 180,
        period: request.period ?? 'alltime',
        country: request.country,
        limit: request.limit ?? 50,
      },
      { allowAnonymous: true },
    );
  }

  getStats(durationSeconds: RushDuration = 180) {
    return this.api.get(
      this.endpoints.stats,
      isRushStatsResponse,
      { durationSeconds },
    );
  }

  getHistory(request: RushHistoryRequest = {}) {
    return this.api.get(
      this.endpoints.history,
      isRushHistoryResponse,
      {
        durationSeconds: request.durationSeconds,
        page: request.page ?? 1,
        pageSize: request.pageSize ?? 20,
      },
    );
  }

  private requireSessionId(sessionId: string): void {
    if (!isGuid(sessionId)) {
      throw new Error('INVALID_RUSH_SESSION_ID');
    }
  }
}
