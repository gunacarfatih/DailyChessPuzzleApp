import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';

import {
  provideHttpClientTesting,
  HttpTestingController,
} from '@angular/common/http/testing';

import { PuzzleApi } from './puzzle-api';
import { ClientId } from './client-id';
import { AuthSessionStore } from './auth-session-store';
import { ApiError } from '../models/api-error';

import { environment } from '../../../environments/environment';

import {
  createPuzzleToday,
  createPuzzleSession,
  TEST_CLIENT_ID,
  TEST_OPERATION_ID,
} from '../testing/puzzle-response-fixture';

describe('PuzzleApi', () => {
  let service: PuzzleApi;
  let http: HttpTestingController;
  let auth: AuthSessionStore;

  const base = environment.apiBaseUrl.replace(/\/+$/, '');

  const operation = {
    sessionId: 10,
    expectedMoveIndex: 1,
    operationId: TEST_OPERATION_ID,
  };

  const move = {
    ...operation,
    uci: 'e7e5',
  };

  function envelope(data: unknown) {
    return {
      success: true,
      status: 200,
      data,
    };
  }

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [
        provideHttpClient(),
        provideHttpClientTesting(),
        {
          provide: ClientId,
          useValue: {
            getClientId: () => TEST_CLIENT_ID,
          },
        },
      ],
    });

    service = TestBed.inject(PuzzleApi);
    http = TestBed.inject(HttpTestingController);
    auth = TestBed.inject(AuthSessionStore);
  });

  afterEach(() => {
    http.verify();
  });

  it('should retrieve the daily puzzle', () => {
    const response = createPuzzleToday();
    const next = vi.fn();

    service.getToday().subscribe(next);

    const req = http.expectOne(
      request => request.url === `${base}/api/puzzle/today`,
    );

    expect(req.request.method).toBe('GET');
    expect(req.request.params.get('clientId')).toBe(TEST_CLIENT_ID);

    req.flush(envelope(response));

    expect(next).toHaveBeenCalledWith(response);
  });

  it('should start a daily session', () => {
    const response = createPuzzleSession();
    const next = vi.fn();

    service.startSession().subscribe(next);

    const req = http.expectOne(
      request => request.url === `${base}/api/puzzle/session/start`,
    );

    expect(req.request.method).toBe('POST');
    expect(req.request.body).toBeNull();
    expect(req.request.params.get('clientId')).toBe(TEST_CLIENT_ID);
    expect(req.request.params.get('requireCleanPractice')).toBe('false');

    req.flush(envelope(response));

    expect(next).toHaveBeenCalledWith(response);
  });

  it('should request a clean practice session', () => {
    service.startSession(true).subscribe();

    const req = http.expectOne(
      request => request.url === `${base}/api/puzzle/session/start`,
    );

    expect(req.request.params.get('requireCleanPractice')).toBe('true');

    req.flush(envelope(createPuzzleSession()));
  });

  it('should retrieve session status', () => {
    const next = vi.fn();

    service.getSessionStatus(10).subscribe(next);

    const req = http.expectOne(
      request => request.url === `${base}/api/puzzle/session/10/status`,
    );

    expect(req.request.method).toBe('GET');
    expect(req.request.params.get('clientId')).toBe(TEST_CLIENT_ID);

    const response = createPuzzleSession();

    req.flush(envelope(response));

    expect(next).toHaveBeenCalledWith(response);
  });

  it('should submit a move with the operation ID', () => {
    const next = vi.fn();

    service.submitMove(move).subscribe(next);

    const req = http.expectOne(`${base}/api/puzzle/move`);

    expect(req.request.method).toBe('POST');

    expect(req.request.body).toEqual({
      ...move,
      clientId: TEST_CLIENT_ID,
    });

    const response = createPuzzleSession({
      playedMoves: ['e2e4', 'e7e5', 'g1f3'],
      currentMoveIndex: 3,
    });

    req.flush(envelope(response));

    expect(next).toHaveBeenCalledWith(response);
  });

  it('should preserve the operation ID on resubscription', () => {
    const request$ = service.submitMove(move);

    request$.subscribe();

    const first = http.expectOne(`${base}/api/puzzle/move`);

    expect(first.request.body.operationId).toBe(TEST_OPERATION_ID);

    first.flush(envelope(createPuzzleSession()));

    request$.subscribe();

    const second = http.expectOne(`${base}/api/puzzle/move`);

    expect(second.request.body).toEqual(first.request.body);

    second.flush(envelope(createPuzzleSession()));
  });

  it('should send hint parameters in the query string', () => {
    const next = vi.fn();

    service.useHint(operation).subscribe(next);

    const req = http.expectOne(
      request => request.url === `${base}/api/puzzle/hint`,
    );

    expect(req.request.method).toBe('POST');
    expect(req.request.body).toBeNull();
    expect(req.request.params.get('sessionId')).toBe('10');
    expect(req.request.params.get('clientId')).toBe(TEST_CLIENT_ID);
    expect(req.request.params.get('expectedMoveIndex')).toBe('1');
    expect(req.request.params.get('operationId')).toBe(TEST_OPERATION_ID);

    const response = createPuzzleSession({
      usedHint: true,
      hintCount: 1,
      canUseHint: false,
      hintFromSquare: 'e7',
      hintToSquare: 'e5',
      hintSquare: 'e7',
    });

    req.flush(envelope(response));

    expect(next).toHaveBeenCalledWith(response);
  });

  it('should accept a 204 reset response', () => {
    const next = vi.fn();

    service.resetSession(10).subscribe(next);

    const req = http.expectOne(
      request => request.url === `${base}/api/puzzle/session/10/reset`,
    );

    expect(req.request.method).toBe('POST');
    expect(req.request.params.get('clientId')).toBe(TEST_CLIENT_ID);

    req.flush(null, {
      status: 204,
      statusText: 'No Content',
    });

    expect(next).toHaveBeenCalledWith(undefined);
  });

  it('should reject an invalid today response', () => {
    const error = vi.fn();

    service.getToday().subscribe({ error });

    http.expectOne(
      request => request.url === `${base}/api/puzzle/today`,
    ).flush(envelope({ id: 100 }));

    expect(error).toHaveBeenCalledWith(
      expect.objectContaining({
        errorCode: 'INVALID_PUZZLE_RESPONSE',
      }),
    );
  });

  it('should reject a session with illegal history', () => {
    const error = vi.fn();

    service.startSession().subscribe({ error });

    http.expectOne(
      request => request.url === `${base}/api/puzzle/session/start`,
    ).flush(envelope(createPuzzleSession({
      playedMoves: ['e2e5'],
    })));

    expect(error).toHaveBeenCalledWith(
      expect.objectContaining({
        errorCode: 'INVALID_PUZZLE_RESPONSE',
      }),
    );
  });

  it('should reject a mismatched session ID', () => {
    const error = vi.fn();

    service.submitMove(move).subscribe({ error });

    http.expectOne(`${base}/api/puzzle/move`)
      .flush(envelope(createPuzzleSession({
        sessionId: 99,
      })));

    expect(error).toHaveBeenCalledWith(
      expect.objectContaining({
        errorCode: 'INVALID_PUZZLE_RESPONSE',
      }),
    );
  });

  it('should reject an invalid session ID before HTTP', () => {
    const error = vi.fn();

    service.getSessionStatus(0).subscribe({ error });

    expect(error).toHaveBeenCalledWith(
      expect.objectContaining({
        errorCode: 'SESSION_ID_REQUIRED',
      }),
    );
  });

  it('should reject invalid UCI before HTTP', () => {
    const error = vi.fn();

    service.submitMove({
      ...move,
      uci: 'invalid',
    }).subscribe({ error });

    expect(error).toHaveBeenCalledWith(
      expect.objectContaining({
        errorCode: 'INVALID_UCI',
      }),
    );
  });

  it('should reject an invalid operation ID before HTTP', () => {
    const error = vi.fn();

    service.useHint({
      ...operation,
      operationId: '',
    }).subscribe({ error });

    expect(error).toHaveBeenCalledWith(
      expect.objectContaining({
        errorCode: 'INVALID_OPERATION_ID',
      }),
    );
  });

  it('should reject a negative move index before HTTP', () => {
    const error = vi.fn();

    service.submitMove({
      ...move,
      expectedMoveIndex: -1,
    }).subscribe({ error });

    expect(error).toHaveBeenCalledWith(
      expect.objectContaining({
        errorCode: 'INVALID_MOVE_INDEX',
      }),
    );
  });

  it('should reject responses from an older auth generation', () => {
    const next = vi.fn();
    const error = vi.fn();

    service.submitMove(move).subscribe({ next, error });

    const req = http.expectOne(`${base}/api/puzzle/move`);

    auth.clearSession();

    req.flush(envelope(createPuzzleSession()));

    expect(next).not.toHaveBeenCalled();

    expect(error).toHaveBeenCalledWith(
      expect.objectContaining({
        errorCode: 'AUTH_SESSION_CHANGED',
      }),
    );
  });

  it('should preserve backend error codes', () => {
    const error = vi.fn();

    service.submitMove(move).subscribe({ error });

    http.expectOne(`${base}/api/puzzle/move`).flush(
      {
        success: false,
        status: 409,
        errorCode: 'SESSION_VERSION_CONFLICT',
      },
      {
        status: 409,
        statusText: 'Conflict',
      },
    );

    expect(error).toHaveBeenCalledWith(
      expect.objectContaining({
        errorCode: 'SESSION_VERSION_CONFLICT',
        status: 409,
      }),
    );
  });

  it('should normalize a rate limit error', () => {
    const error = vi.fn();

    service.useHint(operation).subscribe({ error });

    http.expectOne(
      request => request.url === `${base}/api/puzzle/hint`,
    ).flush(
      {
        success: false,
        status: 429,
        errorCode: 'RATE_LIMIT_EXCEEDED',
      },
      {
        status: 429,
        statusText: 'Too Many Requests',
      },
    );

    expect(error).toHaveBeenCalledWith(expect.any(ApiError));

    expect(error).toHaveBeenCalledWith(
      expect.objectContaining({
        status: 429,
        errorCode: 'RATE_LIMIT_EXCEEDED',
      }),
    );
  });
});