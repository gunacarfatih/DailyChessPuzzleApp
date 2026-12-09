import { ApiEndpoints } from '../constants/api-endpoints';
import { HttpParams } from '@angular/common/http';
import { inject, Injectable } from '@angular/core';
import { defer, map, Observable } from 'rxjs';

import { Api } from './api';
import { AuthSessionStore } from './auth-session-store';

import { ApiError } from '../models/api-error';
import { ApiResponse } from '../models/api-response';

import {
  isNonNegativeInteger,
  isUciMove,
} from '../models/puzzle-response';

import { isOperationId } from '../models/puzzle-request';

import {
  BonusPuzzleResponse,
  BonusOperationResponse,
  BonusPuzzleSubmitResponse,
  isBonusPuzzleResponse,
  isBonusOperationResponse,
  isBonusPuzzleSubmitResponse,
  restoreBonusPosition,
} from '../models/bonus-response';

import {
  BonusOperationRequest,
  BonusMoveRequest,
  BonusHintRequest,
} from '../models/bonus-request';



@Injectable({ providedIn: 'root' })
export class BonusApi {
  private readonly api = inject(Api);
  private readonly auth = inject(AuthSessionStore);

  getStatus(): Observable<BonusPuzzleResponse> {
    return this.execute(
      () => this.api.get<unknown>(ApiEndpoints.bonus.puzzle),
      isBonusPuzzleResponse,
    ).pipe(
      map(response => this.validatePosition(response)),
    );
  }

  start(): Observable<BonusPuzzleResponse> {
    return this.execute(
      () => this.api.post<unknown>(
        ApiEndpoints.bonus.start,
        null,
      ),
      isBonusPuzzleResponse,
    ).pipe(
      map(response => this.validatePosition(response)),
    );
  }

  submitMove(
    request: BonusMoveRequest,
  ): Observable<BonusOperationResponse> {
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
          ApiEndpoints.bonus.move,
          {
            uci: operation.uci,
            expectedMoveIndex: operation.expectedMoveIndex,
            operationId: operation.operationId,
          },
        );
      },
      isBonusOperationResponse,
    ).pipe(
      map(response => this.validatePosition(response)),
    );
  }

  useHint(
    request: BonusHintRequest,
  ): Observable<BonusOperationResponse> {
    const operation = { ...request };

    return this.execute(
      () => {
        this.validateOperation(operation);

        const params = new HttpParams()
          .set('operationId', operation.operationId)
          .set(
            'expectedMoveIndex',
            operation.expectedMoveIndex,
          );

        return this.api.post<unknown>(
          ApiEndpoints.bonus.hint,
          null,
          { params },
        );
      },
      isBonusOperationResponse,
    ).pipe(
      map(response => this.validatePosition(response)),
    );
  }

  submit(): Observable<BonusPuzzleSubmitResponse> {
    return this.execute(
      () => this.api.post<unknown>(
        ApiEndpoints.bonus.submit,
        null,
      ),
      isBonusPuzzleSubmitResponse,
    );
  }

  private execute<T>(
    request: () => Observable<ApiResponse<unknown>>,
    validate: (value: unknown) => value is T,
  ): Observable<T> {
    return defer(() => {
      const generation = this.auth.generation();

      if (!this.auth.isAuthenticated()) {
        throw new ApiError(
          'authentication',
          401,
          'AUTHENTICATION_REQUIRED',
        );
      }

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

  private validateOperation(
    request: BonusOperationRequest,
  ): void {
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

  private validatePosition<T extends {
    readonly fen: string | null;
    readonly playedMoves: readonly string[];
  }>(response: T): T {
    if (
      response.fen !== null &&
      restoreBonusPosition(response) === null
    ) {
      throw this.invalidResponse();
    }

    return response;
  }

  private invalidResponse(): ApiError {
    return new ApiError(
      'invalidResponse',
      null,
      'INVALID_BONUS_RESPONSE',
    );
  }
}