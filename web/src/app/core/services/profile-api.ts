import { HttpParams } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable, defer, map } from 'rxjs';

import { Api } from './api';
import { AuthSessionStore } from './auth-session-store';
import { ApiError } from '../models/api-error';

import {
  ProfileSummary,
  ProfileHistoryResponse,
  ProfileWatchData,
  isProfileSummary,
  isProfileHistoryResponse,
  isProfileWatchData,
} from '../models/profile-response';

import {
  PROFILE_DEFAULT_PAGE_SIZE,
  ProfileHistoryRequest,
  isProfileHistoryRequest,
  isProfileAttemptId,
} from '../models/profile-request';

@Injectable({ providedIn: 'root' })
export class ProfileApi {
  private readonly api = inject(Api);
  private readonly auth = inject(AuthSessionStore);

  getProfile(): Observable<ProfileSummary> {
    return defer(() => {
      const generation = this.requireSession();

      return this.api.get<ProfileSummary>('/api/profile').pipe(
        map(response => {
          this.auth.ensureCurrentGeneration(generation);

          if (
            !response.success
            || !isProfileSummary(response.data)
          ) {
            throw new ApiError(
              'invalidResponse',
              null,
              'INVALID_PROFILE_RESPONSE',
            );
          }

          return response.data;
        }),
      );
    });
  }

  getHistory(
    request: ProfileHistoryRequest = {},
  ): Observable<ProfileHistoryResponse> {
    return defer(() => {
      const generation = this.requireSession();

      if (!isProfileHistoryRequest(request)) {
        throw new ApiError(
          'api',
          400,
          'INVALID_PROFILE_HISTORY_REQUEST',
        );
      }

      const page = request.page ?? 1;
      const pageSize =
        request.pageSize ?? PROFILE_DEFAULT_PAGE_SIZE;

      const params = new HttpParams()
        .set('page', page)
        .set('pageSize', pageSize);

      return this.api.get<ProfileHistoryResponse>(
        '/api/profile/history',
        { params },
      ).pipe(
        map(response => {
          this.auth.ensureCurrentGeneration(generation);

          if (
            !response.success
            || !isProfileHistoryResponse(response.data)
            || response.data.page !== page
            || response.data.pageSize !== pageSize
          ) {
            throw new ApiError(
              'invalidResponse',
              null,
              'INVALID_PROFILE_HISTORY_RESPONSE',
            );
          }

          return response.data;
        }),
      );
    });
  }

  getWatchData(
    attemptId: number,
  ): Observable<ProfileWatchData> {
    return defer(() => {
      const generation = this.requireSession();

      if (!isProfileAttemptId(attemptId)) {
        throw new ApiError(
          'api',
          400,
          'INVALID_PROFILE_ATTEMPT_ID',
        );
      }

      return this.api.get<ProfileWatchData>(
        `/api/profile/history/${attemptId}/watch`,
      ).pipe(
        map(response => {
          this.auth.ensureCurrentGeneration(generation);

          if (
            !response.success
            || !isProfileWatchData(response.data)
            || response.data.id !== attemptId
          ) {
            throw new ApiError(
              'invalidResponse',
              null,
              'INVALID_PROFILE_WATCH_RESPONSE',
            );
          }

          return response.data;
        }),
      );
    });
  }

  private requireSession(): number {
    if (!this.auth.isAuthenticated()) {
      throw new ApiError(
        'authentication',
        401,
        'AUTHENTICATION_REQUIRED',
      );
    }

    return this.auth.generation();
  }
}