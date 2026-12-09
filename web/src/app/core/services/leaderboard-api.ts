import { HttpParams } from '@angular/common/http';
import { inject, Injectable } from '@angular/core';
import { defer, map, Observable } from 'rxjs';

import { Api } from './api';
import { AuthSessionStore } from './auth-session-store';

import { ApiEndpoints } from '../constants/api-endpoints';
import { ApiError } from '../models/api-error';

import {
  LeaderboardResponse,
  isLeaderboardResponse,
} from '../models/leaderboard-response';

import {
  DEFAULT_LEADERBOARD_LIMIT,
  isValidLeaderboardRequest,
  LeaderboardRequest,
  normalizeLeaderboardCountry,
} from '../models/leaderboard-request';

@Injectable({ providedIn: 'root' })
export class LeaderboardApi {
  private readonly api = inject(Api);
  private readonly auth = inject(AuthSessionStore);

  getLeaderboard(
    request: LeaderboardRequest = {},
  ): Observable<LeaderboardResponse> {
    return defer(() => {
      const generation = this.auth.generation();

      const limit = request.limit ??
        DEFAULT_LEADERBOARD_LIMIT;

      if (
        !Number.isInteger(limit) ||
        limit < 1 ||
        limit > 100
      ) {
        throw new ApiError(
          'api',
          400,
          'INVALID_LEADERBOARD_LIMIT',
        );
      }

      const params: Record<string, string> = {
        limit: String(limit),
      };

      const country = normalizeLeaderboardCountry(
        request.country,
      );

      if (request.country?.trim() && !country) {
        throw new ApiError(
          'api',
          400,
          'INVALID_COUNTRY_CODE',
        );
      }

      if (country) {
        params['country'] = country;
      }

      if (!isValidLeaderboardRequest(request)) {
        throw new ApiError(
          'api',
          400,
          'INVALID_LEADERBOARD_REQUEST',
        );
      }

      if (request.period) {
        params['period'] = request.period;
      }

      if (request.startDate) {
        params['startDate'] = request.startDate;
      }

      if (request.endDate) {
        params['endDate'] = request.endDate;
      }

      return this.api.get<LeaderboardResponse>(
        ApiEndpoints.leaderboard.list,
        { params: new HttpParams({ fromObject: params }) },
      ).pipe(
        map(response => {
          this.auth.ensureCurrentGeneration(generation);

          if (
            !response.success ||
            !isLeaderboardResponse(response.data)
          ) {
            throw new ApiError(
              'invalidResponse',
              null,
              'INVALID_LEADERBOARD_RESPONSE',
            );
          }

          return response.data;
        }),
      );
    });
  }
}