import { cookieAuthCoordinatorTestProvider } from '../testing/cookie-auth-coordinator-fixture';
import { createAuthResponse } from '../testing/auth-response-fixture';
import { TestBed } from '@angular/core/testing';

import {
  provideHttpClient,
  withInterceptors,
} from '@angular/common/http';

import {
  HttpTestingController,
  provideHttpClientTesting,
} from '@angular/common/http/testing';

import { environment } from '../../../environments/environment';

import { ApiEndpoints } from '../constants/api-endpoints';
import { ApiError } from '../models/api-error';
import { authInterceptor } from '../interceptors/auth-interceptor';
import { errorInterceptor } from '../interceptors/error-interceptor';

import { Auth } from './auth';
import { AuthSessionStore } from './auth-session-store';

describe('Auth service', () => {
  let auth: Auth;
  let store: AuthSessionStore;
  let http: HttpTestingController;


  const url = (endpoint: string) =>
    environment.apiBaseUrl + endpoint;

  const loginUrl = url(ApiEndpoints.auth.login);
  const registerUrl = url(ApiEndpoints.auth.register);

  const credentials = {
    email: 'test@example.com',
    password: 'TestPassword123!',
  };

  const session = createAuthResponse({
    userId: 1,
    accessToken: 'access-token',
  });

  const registration = {
    username: 'testuser',
    firstName: 'Test',
    lastName: 'User',
    email: 'test@example.com',
    password: 'TestPassword123!',
    countryCode: 'TR',
  };

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [
        cookieAuthCoordinatorTestProvider,
        provideHttpClient(
          withInterceptors([
            errorInterceptor,
            authInterceptor,
          ]),
        ),
        provideHttpClientTesting(),
        
      ],
    });

    auth = TestBed.inject(Auth);
    store = TestBed.inject(AuthSessionStore);
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    http.verify();
  });

  it('should create the service', () => {
    expect(auth).toBeTruthy();
  });

  it('should login and start a session', () => {
    auth.login(credentials).subscribe();

    const request = http.expectOne(loginUrl);

    expect(request.request.method).toBe('POST');

    expect(request.request.body).toEqual(credentials);

    request.flush({
      success: true,
      data: session,
    });

    expect(auth.isAuthenticated()).toBe(true);
    expect(auth.userId()).toBe(1);
    expect(store.accessToken()).toBe('access-token');
  });

  it('should trim the email but preserve the password', () => {
    auth.login({
      email: ' test@example.com ',
      password: ' password ',
    }).subscribe();

    const request = http.expectOne(loginUrl);

    expect(request.request.body.email)
      .toBe('test@example.com');

    expect(request.request.body.password)
      .toBe(' password ');

    request.flush({
      success: true,
      data: session,
    });
  });

  it('should reject invalid login responses', () => {
    let failure: ApiError | undefined;

    auth.login(credentials).subscribe({
      error: error => failure = error,
    });

    http.expectOne(loginUrl).flush({
      success: true,
      data: {},
    });

    expect(auth.isAuthenticated()).toBe(false);

    expect(failure?.errorCode)
      .toBe('INVALID_AUTH_RESPONSE');
  });

  it('should not authenticate after a failed login', () => {
    let failure: ApiError | undefined;

    auth.login(credentials).subscribe({
      error: error => failure = error,
    });

    http.expectOne(loginUrl).flush(null, {
      status: 401,
      statusText: 'Unauthorized',
    });

    expect(auth.isAuthenticated()).toBe(false);
    expect(failure?.status).toBe(401);
  });

  it('should reject login responses after session invalidation', () => {
    let failure: ApiError | undefined;

    auth.login(credentials).subscribe({
      error: error => failure = error,
    });

    const request = http.expectOne(loginUrl);

    store.clearSession();

    request.flush({
      success: true,
      data: session,
    });

    expect(auth.isAuthenticated()).toBe(false);

    expect(failure?.errorCode)
      .toBe('AUTH_SESSION_CHANGED');
  });

  it('should register without opening a session', () => {
    let ticket: string | undefined;

    auth.register(registration).subscribe(
      result => ticket = result.verificationTicket,
    );

    const request = http.expectOne(registerUrl);

    expect(request.request.method).toBe('POST');

    expect(request.request.body)
      .toEqual(registration);

    expect(request.request.body.clientId)
      .toBeUndefined();

    request.flush({
      success: true,
      data: {
        verificationTicket: 'A1'.repeat(32),
      },
    }, {
      status: 202,
      statusText: 'Accepted',
    });

    expect(ticket).toBe('A1'.repeat(32));
    expect(auth.isAuthenticated()).toBe(false);
  });

  it('should normalize registration fields', () => {
    auth.register({
      ...registration,
      username: ' testuser ',
      countryCode: ' tr ',
    }).subscribe();

    const request = http.expectOne(registerUrl);

    expect(request.request.body.username)
      .toBe('testuser');

    expect(request.request.body.countryCode)
      .toBe('TR');

    request.flush({
      success: true,
      data: {
        verificationTicket: 'A1'.repeat(32),
      },
    });
  });

  it('should reject a missing verification ticket', () => {
    let failure: ApiError | undefined;

    auth.register(registration).subscribe({
      error: error => failure = error,
    });

    http.expectOne(registerUrl).flush({
      success: true,
      data: {},
    });

    expect(failure?.errorCode)
      .toBe('INVALID_REGISTRATION_RESPONSE');
  });

  it('should verify registration without opening a session', () => {
    auth.verifyRegistration({
      verificationTicket: 'A1'.repeat(32),
      code: '123456',
    }).subscribe();

    const request = http.expectOne(
      url(ApiEndpoints.auth.registrationVerify),
    );

    expect(request.request.body).toEqual({
      verificationTicket: 'A1'.repeat(32),
      code: '123456',
    });

    request.flush({
      success: true,
      data: {
        emailVerified: true,
      },
    });

    expect(auth.isAuthenticated()).toBe(false);
  });

  it('should resend the registration verification', () => {
    auth.resendRegistrationVerification(
      'A1'.repeat(32),
    ).subscribe();

    const request = http.expectOne(
      url(ApiEndpoints.auth.registrationResend),
    );

    expect(request.request.body).toEqual({
      verificationTicket: 'A1'.repeat(32),
    });

    request.flush({
      success: true,
      data: {
        accepted: true,
      },
    });
  });

  it('should logout through the session service', () => {
    store.startSession(session);

    auth.logout().subscribe();

    expect(auth.isAuthenticated()).toBe(true);

    http.expectOne(
      url(ApiEndpoints.auth.logout),
    ).flush({});

    expect(auth.isAuthenticated()).toBe(false);
  });
});
