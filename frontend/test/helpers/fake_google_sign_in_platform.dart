import 'dart:async';

import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

class FakeGoogleSignInPlatform extends GoogleSignInPlatform {
  final List<String> calls = [];

  final StreamController<AuthenticationEvent> _events =
      StreamController<AuthenticationEvent>.broadcast(sync: true);

  int initCalls = 0;
  int authenticateCalls = 0;
  int signOutCalls = 0;
  int disconnectCalls = 0;
  int lightweightAuthenticationCalls = 0;

  InitParameters? lastInitParameters;

  String accountId = 'google-user-1';
  String email = 'user1@example.test';
  String? idToken = 'fake-google-id-token';

  bool emitSignInEvent = true;
  bool emitSignOutEvent = true;

  Future<void> Function()? onInit;
  Future<void> Function()? onSignOut;
  Future<void> Function()? onDisconnect;

  Future<AuthenticationResults> Function()? onAuthenticate;

  AuthenticationResults? lightweightResult;

  @override
  Stream<AuthenticationEvent> get authenticationEvents => _events.stream;

  AuthenticationResults createResult({String? userId, String? userEmail}) {
    return AuthenticationResults(
      user: GoogleSignInUserData(
        id: userId ?? accountId,
        email: userEmail ?? email,
        displayName: 'Test Google User',
      ),
      authenticationTokens: AuthenticationTokenData(idToken: idToken),
    );
  }

  void emitAccount(AuthenticationResults result) {
    _events.add(
      AuthenticationEventSignIn(
        user: result.user,
        authenticationTokens: result.authenticationTokens,
      ),
    );
  }

  void emitSignedOut() {
    _events.add(AuthenticationEventSignOut());
  }

  void emitAuthenticationError(GoogleSignInException exception) {
    _events.add(AuthenticationEventException(exception));
  }

  @override
  Future<void> init(InitParameters params) async {
    initCalls++;
    calls.add('init');
    lastInitParameters = params;

    await onInit?.call();
  }

  @override
  bool supportsAuthenticate() => true;

  @override
  bool authorizationRequiresUserInteraction() => false;

  @override
  Future<AuthenticationResults?> attemptLightweightAuthentication(
    AttemptLightweightAuthenticationParameters params,
  ) async {
    lightweightAuthenticationCalls++;
    calls.add('lightweightAuthentication');

    final result = lightweightResult;

    if (result != null && emitSignInEvent) {
      emitAccount(result);
    }

    return result;
  }

  @override
  Future<AuthenticationResults> authenticate(
    AuthenticateParameters params,
  ) async {
    authenticateCalls++;
    calls.add('authenticate');

    final callback = onAuthenticate;

    final result = callback == null ? createResult() : await callback();

    if (emitSignInEvent) {
      emitAccount(result);
    }

    return result;
  }

  @override
  Future<void> signOut(SignOutParams params) async {
    signOutCalls++;
    calls.add('signOut');

    await onSignOut?.call();

    if (emitSignOutEvent) {
      emitSignedOut();
    }
  }

  @override
  Future<void> disconnect(DisconnectParams params) async {
    disconnectCalls++;
    calls.add('disconnect');

    await onDisconnect?.call();

    if (emitSignOutEvent) {
      emitSignedOut();
    }
  }

  @override
  Future<ClientAuthorizationTokenData?> clientAuthorizationTokensForScopes(
    ClientAuthorizationTokensForScopesParameters params,
  ) async {
    throw UnsupportedError(
      'Client authorization is not expected in these tests.',
    );
  }

  @override
  Future<ServerAuthorizationTokenData?> serverAuthorizationTokensForScopes(
    ServerAuthorizationTokensForScopesParameters params,
  ) async {
    throw UnsupportedError(
      'Server authorization is not expected in these tests.',
    );
  }

  @override
  Future<void> clearAuthorizationToken(
    ClearAuthorizationTokenParams params,
  ) async {
    throw UnsupportedError(
      'Authorization token clearing is not expected in these tests.',
    );
  }

  void resetCalls() {
    calls.clear();

    initCalls = 0;
    authenticateCalls = 0;
    signOutCalls = 0;
    disconnectCalls = 0;
    lightweightAuthenticationCalls = 0;
  }

  Future<void> dispose() => _events.close();
}
