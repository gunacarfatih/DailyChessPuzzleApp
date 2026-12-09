import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';

import {
  provideHttpClientTesting,
  HttpTestingController,
} from '@angular/common/http/testing';

import { BonusApi } from './bonus-api';
import { AuthSessionStore } from './auth-session-store';

import { environment } from '../../../environments/environment';

import { createAuthResponse } from '../testing/auth-response-fixture';
import { TEST_OPERATION_ID } from '../testing/puzzle-response-fixture';

import {
  createBonusStatus,
  createActiveBonus,
  createBonusOperation,
  createBonusResult,
} from '../testing/bonus-response-fixture';

describe('BonusApi', () => {
  let service: BonusApi;
  let http: HttpTestingController;
  let auth: AuthSessionStore;

  const base =
    environment.apiBaseUrl.replace(/\/+$/, '') +
    '/api/puzzle/bonus';

  const operation = {
    expectedMoveIndex: 1,
    operationId: TEST_OPERATION_ID,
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
      ],
    });

    service = TestBed.inject(BonusApi);
    http = TestBed.inject(HttpTestingController);
    auth = TestBed.inject(AuthSessionStore);

    auth.startSession(
      createAuthResponse(),
      auth.generation(),
    );
  });

  afterEach(() => {
    http.verify();
  });

  it('retrieves bonus status', () => {
    const next = vi.fn();

    service.getStatus().subscribe(next);

    const req = http.expectOne(base);

    expect(req.request.method).toBe('GET');

    req.flush(envelope(createBonusStatus()));

    expect(next).toHaveBeenCalledWith(createBonusStatus());
  });

  it('starts a bonus session', () => {
    const next = vi.fn();
    const response = createActiveBonus();

    service.start().subscribe(next);

    const req = http.expectOne(`${base}/start`);

    expect(req.request.method).toBe('POST');
    expect(req.request.body).toBeNull();

    req.flush(envelope(response));

    expect(next).toHaveBeenCalledWith(response);
  });

  it('submits a move without client or session ID', () => {
    const move = { ...operation, uci: 'e7e5' };

    service.submitMove(move).subscribe();

    const req = http.expectOne(`${base}/move`);

    expect(req.request.method).toBe('POST');
    expect(req.request.body).toEqual(move);

    req.flush(envelope(createBonusOperation()));
  });

  it('requests a hint with operation parameters', () => {
    service.useHint(operation).subscribe();

    const req = http.expectOne(
      request => request.url === `${base}/hint`,
    );

    expect(req.request.method).toBe('POST');

    expect(req.request.params.get('operationId'))
      .toBe(TEST_OPERATION_ID);

    expect(req.request.params.get('expectedMoveIndex'))
      .toBe('1');

    req.flush(envelope(createBonusOperation()));
  });

  it('submits the final result', () => {
    const next = vi.fn();
    const result = createBonusResult();

    service.submit().subscribe(next);

    const req = http.expectOne(`${base}/submit`);

    expect(req.request.method).toBe('POST');

    req.flush(envelope(result));

    expect(next).toHaveBeenCalledWith(result);
  });

  it('rejects malformed responses', () => {
    const error = vi.fn();

    service.getStatus().subscribe({ error });

    http.expectOne(base).flush(envelope({}));

    expect(error).toHaveBeenCalledWith(
      expect.objectContaining({
        errorCode: 'INVALID_BONUS_RESPONSE',
      }),
    );
  });

  it('rejects invalid operation IDs', () => {
    const error = vi.fn();

    service.useHint({
      ...operation,
      operationId: 'invalid',
    }).subscribe({ error });

    http.expectNone(`${base}/hint`);

    expect(error).toHaveBeenCalled();
  });

  it('rejects negative move indices', () => {
    const error = vi.fn();

    service.useHint({
      ...operation,
      expectedMoveIndex: -1,
    }).subscribe({ error });

    expect(error).toHaveBeenCalled();
  });

  it('rejects invalid UCI moves', () => {
    const error = vi.fn();

    service.submitMove({
      ...operation,
      uci: 'invalid',
    }).subscribe({ error });

    http.expectNone(`${base}/move`);

    expect(error).toHaveBeenCalled();
  });

  it('blocks unauthenticated requests', () => {
    auth.clearSession();

    const error = vi.fn();

    service.getStatus().subscribe({ error });

    http.expectNone(base);

    expect(error).toHaveBeenCalled();
  });

  it('rejects a response after logout', () => {
    const error = vi.fn();
    const next = vi.fn();

    service.getStatus().subscribe({ next, error });

    const req = http.expectOne(base);

    auth.clearSession();

    req.flush(envelope(createBonusStatus()));

    expect(next).not.toHaveBeenCalled();
    expect(error).toHaveBeenCalled();
  });
});