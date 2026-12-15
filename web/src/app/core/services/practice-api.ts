import { Injectable, inject } from '@angular/core';

import { FeatureApi } from './feature-api';
import { ApiEndpoints } from '../constants/api-endpoints';
import { isGuid } from '../models/feature-validation';

import {
  isPracticeSessionResponse,
} from '../models/game-response-validation';

import {
  isThemes,
  isPracticeStatsResponse,
  isThemeStats,
  isPracticeThemeInsightsResponse,
  isPracticeHistoryResponse,
} from '../models/practice-response-validation';

import type {
  PracticeStartRequest,
  PracticeActionRequest,
  PracticeHistoryRequest,
} from '../models/practice';

@Injectable({ providedIn: 'root' })
export class PracticeApi {
  private readonly api = inject(FeatureApi);
  private readonly endpoints = ApiEndpoints.practice;

  start(
    request: PracticeStartRequest,
    clientId?: string,
  ) {
    return this.api.post(
      this.endpoints.start,
      request,
      isPracticeSessionResponse,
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
      isPracticeSessionResponse,
      { clientId },
      { allowAnonymous: true },
    );
  }

  applyAction(
    sessionId: string,
    request: PracticeActionRequest,
    clientId?: string,
  ) {
    this.requireSessionId(sessionId);

    return this.api.post(
      this.endpoints.action(sessionId),
      request,
      isPracticeSessionResponse,
      { clientId },
      { allowAnonymous: true },
    );
  }

  getThemes() {
    return this.api.get(
      this.endpoints.themes,
      isThemes,
      {},
      { allowAnonymous: true },
    );
  }

  getStats() {
    return this.api.get(
      this.endpoints.stats,
      isPracticeStatsResponse,
    );
  }

  getThemeStats() {
    return this.api.get(
      this.endpoints.themeStats,
      isThemeStats,
    );
  }

  getInsights() {
    return this.api.get(
      this.endpoints.insights,
      isPracticeThemeInsightsResponse,
    );
  }

  getHistory(request: PracticeHistoryRequest = {}) {
    return this.api.get(
      this.endpoints.history,
      isPracticeHistoryResponse,
      {
        page: request.page ?? 1,
        pageSize: request.pageSize ?? 20,
        outcome: request.outcome,
      },
    );
  }

  private requireSessionId(sessionId: string): void {
    if (!isGuid(sessionId)) {
      throw new Error('INVALID_PRACTICE_SESSION_ID');
    }
  }
}
