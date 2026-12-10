import { HttpParams } from '@angular/common/http';
import { inject, Injectable } from '@angular/core';
import { defer, map, Observable } from 'rxjs';

import { Api } from './api';
import { ClientId } from './client-id';
import { AuthSessionStore } from './auth-session-store';

import { ApiEndpoints } from '../constants/api-endpoints';
import { ApiError } from '../models/api-error';
import { ApiResponse } from '../models/api-response';

import {
  DailyPuzzleSession,
  PuzzleTodayResponse,
  isDailyPuzzleSession,
  isPuzzleTodayResponse,
  isPositiveInteger,
  isNonNegativeInteger,
  isUciMove,
  restorePuzzlePosition,
} from '../models/puzzle-response';

import {
  PuzzleMoveRequest,
  PuzzleHintRequest,
  PuzzleOperationRequest,
  isOperationId,
} from '../models/puzzle-request';

@Injectable({ providedIn: 'root' })
export class PuzzleApi {
  private readonly api = inject(Api);
  private readonly clientId = inject(ClientId);
  private readonly auth = inject(AuthSessionStore);

  getToday(): Observable<PuzzleTodayResponse> {
    return this.execute(
      () => this.api.get<unknown>(
        ApiEndpoints.puzzle.today,
        { params: this.clientParams() },
      ),
      isPuzzleTodayResponse,
    );
  }

  startSession(
    requireCleanPractice = false,
  ): Observable<DailyPuzzleSession> {
    return this.execute(
      () => this.api.post<unknown>(
        ApiEndpoints.puzzle.start,
        null,
        {
          params: this.clientParams().set(
            'requireCleanPractice',
            requireCleanPractice,
          ),
        },
      ),
      isDailyPuzzleSession,
    ).pipe(
      map(session => this.validatePosition(session)),
    );
  }

  getSessionStatus(
    sessionId: number,
  ): Observable<DailyPuzzleSession> {
    return this.execute(
      () => {
        this.validateSessionId(sessionId);

        return this.api.get<unknown>(
          ApiEndpoints.puzzle.status(sessionId),
          { params: this.clientParams() },
        );
      },
      isDailyPuzzleSession,
    ).pipe(
      map(session =>
        this.validateSessionResponse(session, sessionId),
      ),
    );
  }

  submitMove(
    request: PuzzleMoveRequest,
  ): Observable<DailyPuzzleSession> {
    const operation = { ...request };

    return this.execute(
      () => {
        this.validateOperation(operation);

        if (!isUciMove(operation.uci)) {
          throw new ApiError(
            'api',
            400,
            'INVALID_UCI',
          );
        }

        return this.api.post<unknown>(
          ApiEndpoints.puzzle.move,
          {
            sessionId: operation.sessionId,
            clientId: this.clientId.getClientId(),
            uci: operation.uci,
            expectedMoveIndex: operation.expectedMoveIndex,
            operationId: operation.operationId,
          },
        );
      },
      isDailyPuzzleSession,
    ).pipe(
      map(session =>
        this.validateSessionResponse(
          session,
          operation.sessionId,
        ),
      ),
    );
  }

  useHint(
    request: PuzzleHintRequest,
  ): Observable<DailyPuzzleSession> {
    const operation = { ...request };

    return this.execute(
      () => {
        this.validateOperation(operation);

        const params = this.clientParams()
          .set('sessionId', operation.sessionId)
          .set('operationId', operation.operationId)
          .set(
            'expectedMoveIndex',
            operation.expectedMoveIndex,
          );

        return this.api.post<unknown>(
          ApiEndpoints.puzzle.hint,
          null,
          { params },
        );
      },
      isDailyPuzzleSession,
    ).pipe(
      map(session =>
        this.validateSessionResponse(
          session,
          operation.sessionId,
        ),
      ),
    );
  }

  resetSession(sessionId: number): Observable<void> {
    return defer(() => {
      const generation = this.auth.generation();

      this.validateSessionId(sessionId);

      return this.api.post<unknown>(
        ApiEndpoints.puzzle.reset(sessionId),
        null,
        { params: this.clientParams() },
      ).pipe(
        map(response => {
          this.auth.ensureCurrentGeneration(generation);

          if (response.status !== 204) {
            throw this.invalidResponse();
          }
        }),
      );
    });
  }

  private execute<T>(
    request: () => Observable<ApiResponse<unknown>>,
    validate: (value: unknown) => value is T,
  ): Observable<T> {
    return defer(() => {
      const generation = this.auth.generation();

      return request().pipe(
        map(response => {
          this.auth.ensureCurrentGeneration(generation);

          if (!validate(response.data)) {
            throw this.invalidResponse();
          }

          return response.data;
        }),
      );
    });
  }

  private clientParams(): HttpParams {
    return new HttpParams().set(
      'clientId',
      this.clientId.getClientId(),
    );
  }

  private validateSessionId(sessionId: number): void {
    if (!isPositiveInteger(sessionId)) {
      throw new ApiError(
        'api',
        400,
        'SESSION_ID_REQUIRED',
      );
    }
  }

  private validateOperation(
    request: PuzzleOperationRequest,
  ): void {
    this.validateSessionId(request.sessionId);

    if (!isNonNegativeInteger(request.expectedMoveIndex)) {
      throw new ApiError(
        'api',
        400,
        'INVALID_MOVE_INDEX',
      );
    }

    if (!isOperationId(request.operationId)) {
      throw new ApiError(
        'api',
        400,
        'INVALID_OPERATION_ID',
      );
    }
  }

  private validatePosition(
    session: DailyPuzzleSession,
  ): DailyPuzzleSession {
    if (restorePuzzlePosition(session) === null) {
      throw this.invalidResponse();
    }

    return session;
  }

  private validateSessionResponse(
    session: DailyPuzzleSession,
    expectedSessionId: number,
  ): DailyPuzzleSession {
    if (session.sessionId !== expectedSessionId) {
      throw this.invalidResponse();
    }

    return this.validatePosition(session);
  }

  private invalidResponse(): ApiError {
    return new ApiError(
      'invalidResponse',
      null,
      'INVALID_PUZZLE_RESPONSE',
    );
  }
}