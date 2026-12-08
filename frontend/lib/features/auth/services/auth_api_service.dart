import 'dart:async';

import 'package:dio/dio.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/models/api_response.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../core/storage/client_id_storage.dart';
import '../models/auth_response.dart';

import 'package:flutter/foundation.dart';

class AuthApiService {
  @visibleForTesting
  static HttpClientAdapter Function()? logoutAdapterFactory;
  AuthApiService({Dio? dio, ClientIdStorage? clientIdStorage})
    : _dio = dio ?? ApiClient.dio,
      _authStorage = AuthStorage.instance,
      _clientIdStorage = clientIdStorage ?? ClientIdStorage();

  final Dio _dio;
  final AuthStorage _authStorage;
  final ClientIdStorage _clientIdStorage;

  // Google Web OAuth Client ID.
  // Android Client ID değil, Web Client ID kullanılmalıdır.
  static const String _googleServerClientId =
      '50351820821-cfv637694e6k8nfjm8ve48s28u4o2pef.apps.googleusercontent.com';

  static const String _googleLoginEndpoint = '/api/auth/google';
  static const String _setPasswordEndpoint = '/api/auth/set-password';
  static const String _changePasswordEndpoint = '/api/auth/change-password';

  // Google Sign-In singleton instance.
  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  // Google Sign-In yalnızca bir kez initialize edilir.
  static Future<void>? _googleInitialization;

  // Google SDK işlemlerinin eş zamanlı çalışmasını engeller.
  static Future<void> _googleOperationQueue = Future<void>.value();

  static Future<T> _enqueueGoogleOperation<T>(Future<T> Function() operation) {
    final result = _googleOperationQueue.then<T>((_) => operation());

    _googleOperationQueue = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );

    return result;
  }

  // Backend tarafından doğrulanmış Google oturumunun sahibi.
  static int? _googleSessionUserId;
  static int? _googleSessionGeneration;
  static String? _googleSessionAccountId;
  static String? _activeGoogleAccountId;

  static const Duration _googleCleanupTimeout = Duration(seconds: 5);

  static void _handleGoogleAuthenticationEvent(
    GoogleSignInAuthenticationEvent event,
  ) {
    if (event is GoogleSignInAuthenticationEventSignIn) {
      final accountId = event.user.id;

      if (_googleSessionAccountId != accountId) {
        _clearGoogleSessionOwner();
      }

      _activeGoogleAccountId = accountId;
    } else if (event is GoogleSignInAuthenticationEventSignOut) {
      _activeGoogleAccountId = null;
      _clearGoogleSessionOwner();
    }
  }

  static void _clearGoogleSessionOwner() {
    _googleSessionUserId = null;
    _googleSessionGeneration = null;
    _googleSessionAccountId = null;
  }

  static void _setGoogleSessionOwner({
    required int userId,
    required int generation,
    required String accountId,
  }) {
    if (_activeGoogleAccountId != accountId) {
      _clearGoogleSessionOwner();
      return;
    }

    _googleSessionUserId = userId;
    _googleSessionGeneration = generation;
    _googleSessionAccountId = accountId;
  }

  static bool _ownsGoogleSession({
    required int userId,
    required int generation,
  }) {
    return _googleSessionUserId == userId &&
        _googleSessionGeneration == generation &&
        _googleSessionAccountId != null &&
        _googleSessionAccountId == _activeGoogleAccountId;
  }

  Future<void> _cleanupDeletedGoogleSession({
    required int userId,
    required int generation,
  }) {
    // Sahipligi olmayan oturumlar Google kuyruguna girmez.
    if (!_authStorage.isCurrentGeneration(generation + 1) ||
        !_ownsGoogleSession(userId: userId, generation: generation)) {
      return Future<void>.value();
    }

    return _enqueueGoogleOperation<void>(() async {
      // Yeni bir Checkrix oturumu baslatildiysa dokunma.
      if (!_authStorage.isCurrentGeneration(generation + 1)) {
        return;
      }

      // Google oturumu silinen hesaba ait olmali.
      if (!_ownsGoogleSession(userId: userId, generation: generation)) {
        return;
      }

      final deletedGoogleAccountId = _googleSessionAccountId;

      _clearGoogleSessionOwner();

      try {
        await _googleSignIn.disconnect();
      } catch (_) {
        debugPrint('Google disconnect failed.');

        // Yeni Checkrix oturumuna veya farkli Google hesabina dokunma.
        if (!_authStorage.isCurrentGeneration(generation + 1) ||
            (_activeGoogleAccountId != null &&
                _activeGoogleAccountId != deletedGoogleAccountId)) {
          return;
        }

        try {
          await _googleSignIn.signOut();
        } catch (_) {
          debugPrint('Google signOut failed.');
        }
      }
    });
  }

  Future<void> _initializeGoogleSignIn() async {
    _googleInitialization ??= _initializeGoogleSignInInternal();

    await _googleInitialization;
  }

  static Future<void> _initializeGoogleSignInInternal() async {
    await _googleSignIn.initialize(serverClientId: _googleServerClientId);

    _googleSignIn.authenticationEvents.listen(
      _handleGoogleAuthenticationEvent,
      onError: (Object error, StackTrace stackTrace) {
        _activeGoogleAccountId = null;
        _clearGoogleSessionOwner();
      },
    );
  }

  Future<void> _prepareGoogleAuthentication(int generation) async {
    _authStorage.ensureCurrentGeneration(generation);

    _clearGoogleSessionOwner();
    _activeGoogleAccountId = null;

    await _googleSignIn.signOut();

    _authStorage.ensureCurrentGeneration(generation);
  }

  // İsteğin ait olduğu oturum neslini belirler.
  Options _getSessionOptions(int generation) {
    _authStorage.ensureCurrentGeneration(generation);

    return Options(extra: {ApiClient.sessionGenerationKey: generation});
  }

  // JWT gerektiren isteklerde Authorization başlığı
  // ve ilgili oturum nesli birlikte gönderilir.
  Future<Options> _getAuthenticatedOptions(int generation) async {
    _authStorage.ensureCurrentGeneration(generation);

    final token = await _authStorage.getAccessToken();

    _authStorage.ensureCurrentGeneration(generation);

    if (token == null || token.isEmpty) {
      throw Exception('Oturum süresi dolmuş. Lütfen tekrar giriş yap.');
    }

    return Options(
      headers: {'Authorization': 'Bearer $token'},
      extra: {ApiClient.sessionGenerationKey: generation},
    );
  }

  // Yeni kullanıcı kaydı oluşturur.
  // Misafir ClientId gönderilmez.
  // Yeni hesap bağımsız olarak oluşturulur.
  Future<ApiResponse<Map<String, dynamic>>> register({
    required String username,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    String? countryCode,
  }) async {
    final requestData = <String, dynamic>{
      'username': username.trim(),
      'firstName': firstName.trim(),
      'lastName': lastName.trim(),
      'email': email.trim(),
      'password': password,
      'countryCode': countryCode,
    };

    return _postMap(ApiConstants.registerEndpoint, requestData);
  }

  Future<ApiResponse<Map<String, dynamic>>> requestPasswordReset({
    required String email,
  }) => _postMap(ApiConstants.requestPasswordResetEndpoint, {
    'email': email.trim(),
  });

  Future<ApiResponse<Map<String, dynamic>>> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) => _postMap(ApiConstants.resetPasswordEndpoint, {
    'email': email.trim(),
    'code': code.trim(),
    'newPassword': newPassword,
  });

  Future<ApiResponse<Map<String, dynamic>>> verifyRegistration({
    required String verificationTicket,
    required String code,
  }) => _postMap(ApiConstants.registrationVerifyEndpoint, {
    'verificationTicket': verificationTicket,
    'code': code.trim(),
  });

  Future<ApiResponse<Map<String, dynamic>>> resendRegistrationVerification({
    required String verificationTicket,
  }) => _postMap(ApiConstants.registrationResendEndpoint, {
    'verificationTicket': verificationTicket,
  });

  Future<ApiResponse<Map<String, dynamic>>> requestLegacyVerification({
    required String email,
    required String password,
  }) => _postMap(ApiConstants.legacyVerificationRequestEndpoint, {
    'email': email.trim(),
    'password': password,
  });

  Future<ApiResponse<Map<String, dynamic>>> confirmLegacyVerification({
    required String email,
    required String password,
    required String code,
  }) => _postMap(ApiConstants.legacyVerificationConfirmEndpoint, {
    'email': email.trim(),
    'password': password,
    'code': code.trim(),
  });

  Future<ApiResponse<Map<String, dynamic>>> requestEmailChange({
    required String newEmail,
    required String currentPassword,
  }) => _postMap(ApiConstants.emailChangeRequestEndpoint, {
    'newEmail': newEmail.trim(),
    'currentPassword': currentPassword,
  }, authenticated: true);

  Future<ApiResponse<Map<String, dynamic>>> confirmEmailChange({
    required String newEmail,
    required String currentPassword,
    required String code,
  }) => _postMap(ApiConstants.emailChangeConfirmEndpoint, {
    'newEmail': newEmail.trim(),
    'currentPassword': currentPassword,
    'code': code.trim(),
  }, authenticated: true);

  Future<ApiResponse<Map<String, dynamic>>> _postMap(
    String path,
    Map<String, dynamic> data, {
    bool authenticated = false,
  }) async {
    final generation = _authStorage.sessionGeneration;

    dynamic responseData;

    try {
      final options = authenticated
          ? await _getAuthenticatedOptions(generation)
          : _getSessionOptions(generation);

      _authStorage.ensureCurrentGeneration(generation);

      final response = await _dio.post(path, data: data, options: options);

      responseData = response.data;
    } on DioException catch (exception) {
      _authStorage.ensureCurrentGeneration(generation);

      responseData = exception.response?.data;

      if (responseData is! Map) rethrow;
    }

    _authStorage.ensureCurrentGeneration(generation);

    return ApiResponse<Map<String, dynamic>>.fromJson(
      Map<String, dynamic>.from(responseData as Map),
      fromJsonT: (json) => Map<String, dynamic>.from(json as Map),
    );
  }

  // Mevcut kullanıcıyla e-posta ve şifre üzerinden giriş yapar.
  //
  // Oturum değişikliği AuthProvider tarafından başlatılır.
  // Giriş sonucu yalnızca ilgili oturum nesline kaydedilir.
  Future<ApiResponse<AuthResponse>> login({
    required String email,
    required String password,
    int? expectedGeneration,
  }) async {
    final generation =
        expectedGeneration ?? await _authStorage.beginSessionChange();

    _authStorage.ensureCurrentGeneration(generation);

    final response = await _dio.post(
      ApiConstants.loginEndpoint,
      data: {'email': email.trim(), 'password': password},
      options: _getSessionOptions(generation),
    );

    _authStorage.ensureCurrentGeneration(generation);

    final result = ApiResponse<AuthResponse>.fromJson(
      Map<String, dynamic>.from(response.data as Map),
      fromJsonT: (json) =>
          AuthResponse.fromJson(Map<String, dynamic>.from(json as Map)),
    );

    if (result.success && result.data != null) {
      await _authStorage.saveSession(
        result.data!,
        expectedGeneration: generation,
      );
    }

    _authStorage.ensureCurrentGeneration(generation);

    return result;
  }

  // Google hesabıyla giriş yapar.
  //
  // 1. Google Sign-In başlatılır.
  // 2. Kullanıcı Google hesabını seçer.
  // 3. Google ID Token alınır.
  // 4. Token backend'e gönderilir.
  // 5. Backend JWT'si güvenli şekilde saklanır.
  //
  // Her asenkron aşamadan sonra oturum nesli kontrol edilir.
  Future<ApiResponse<AuthResponse>> loginWithGoogle({
    int? expectedGeneration,
  }) async {
    final generation =
        expectedGeneration ?? await _authStorage.beginSessionChange();

    return _enqueueGoogleOperation(
      () => _loginWithGoogleInternal(expectedGeneration: generation),
    );
  }

  Future<ApiResponse<AuthResponse>> _loginWithGoogleInternal({
    required int expectedGeneration,
  }) async {
    final generation = expectedGeneration;

    _authStorage.ensureCurrentGeneration(generation);

    await _initializeGoogleSignIn();

    _authStorage.ensureCurrentGeneration(generation);

    // Google hesap seçim ekranını aç.
    await _prepareGoogleAuthentication(generation);

    final GoogleSignInAccount account = await _googleSignIn.authenticate();

    _authStorage.ensureCurrentGeneration(generation);

    // Google ID Token al.
    final GoogleSignInAuthentication authentication = account.authentication;

    final String? idToken = authentication.idToken;

    if (idToken == null || idToken.isEmpty) {
      throw Exception('Google ID Token alınamadı.');
    }

    // Mevcut misafir ClientId değerini al.
    final clientId = await _clientIdStorage.getClientId();

    _authStorage.ensureCurrentGeneration(generation);

    // Google ID Token'ı backend'e gönder.
    final response = await _dio.post(
      _googleLoginEndpoint,
      data: {'idToken': idToken, 'clientId': clientId},
      options: _getSessionOptions(generation),
    );

    _authStorage.ensureCurrentGeneration(generation);

    final result = ApiResponse<AuthResponse>.fromJson(
      Map<String, dynamic>.from(response.data as Map),
      fromJsonT: (json) =>
          AuthResponse.fromJson(Map<String, dynamic>.from(json as Map)),
    );

    // Google token'ı değil, backend'in ürettiği JWT saklanır.
    if (result.success && result.data != null) {
      await _authStorage.saveSession(
        result.data!,
        expectedGeneration: generation,
      );

      _authStorage.ensureCurrentGeneration(generation);

      _setGoogleSessionOwner(
        userId: result.data!.userId,
        generation: generation,
        accountId: account.id,
      );
    }

    _authStorage.ensureCurrentGeneration(generation);

    return result;
  }

  // Mevcut kullanıcı hesabına Google hesabı bağlar.
  Future<ApiResponse<Map<String, dynamic>>> linkGoogleAccount({
    required String currentPassword,
  }) {
    final generation = _authStorage.sessionGeneration;

    return _enqueueGoogleOperation(
      () => _linkGoogleAccountInternal(
        currentPassword: currentPassword,
        generation: generation,
      ),
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> _linkGoogleAccountInternal({
    required String currentPassword,
    required int generation,
  }) async {
    _authStorage.ensureCurrentGeneration(generation);

    final userId = await _authStorage.getUserId();

    _authStorage.ensureCurrentGeneration(generation);

    if (userId == null) {
      throw StateError('AUTH_SESSION_CHANGED');
    }

    await _initializeGoogleSignIn();

    _authStorage.ensureCurrentGeneration(generation);

    await _prepareGoogleAuthentication(generation);

    final account = await _googleSignIn.authenticate();

    // Google hesap seçimi sırasında oturum değişmiş olabilir.
    _authStorage.ensureCurrentGeneration(generation);

    final idToken = account.authentication.idToken;

    if (idToken == null || idToken.isEmpty) {
      throw Exception('Google ID Token alınamadı.');
    }

    final options = await _getAuthenticatedOptions(generation);

    _authStorage.ensureCurrentGeneration(generation);

    final response = await _dio.post(
      '/api/auth/link-google',
      data: {'idToken': idToken, 'currentPassword': currentPassword},
      options: options,
    );

    _authStorage.ensureCurrentGeneration(generation);

    final result = ApiResponse<Map<String, dynamic>>.fromJson(
      Map<String, dynamic>.from(response.data as Map),
      fromJsonT: (json) => Map<String, dynamic>.from(json as Map),
    );

    if (result.success) {
      _authStorage.ensureCurrentGeneration(generation);

      _setGoogleSessionOwner(
        userId: userId,
        generation: generation,
        accountId: account.id,
      );
    }

    return result;
  }

  // Google hesabı olan ve henüz şifresi bulunmayan kullanıcı
  // için ilk şifreyi belirler.
  Future<ApiResponse<Map<String, dynamic>>> setPassword({
    required String newPassword,
  }) async {
    final generation = _authStorage.sessionGeneration;

    final options = await _getAuthenticatedOptions(generation);

    _authStorage.ensureCurrentGeneration(generation);

    final response = await _dio.post(
      _setPasswordEndpoint,
      data: {'newPassword': newPassword},
      options: options,
    );

    _authStorage.ensureCurrentGeneration(generation);

    final result = ApiResponse<Map<String, dynamic>>.fromJson(
      Map<String, dynamic>.from(response.data as Map),
      fromJsonT: (json) => Map<String, dynamic>.from(json as Map),
    );

    if (result.success) {
      await _authStorage.updateHasPassword(
        true,
        expectedGeneration: generation,
      );
    }

    _authStorage.ensureCurrentGeneration(generation);

    return result;
  }

  // Mevcut şifresi olan kullanıcının şifresini değiştirir.
  Future<ApiResponse<Map<String, dynamic>>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final generation = _authStorage.sessionGeneration;

    final options = await _getAuthenticatedOptions(generation);

    _authStorage.ensureCurrentGeneration(generation);

    final response = await _dio.post(
      _changePasswordEndpoint,
      data: {'currentPassword': currentPassword, 'newPassword': newPassword},
      options: options,
    );

    _authStorage.ensureCurrentGeneration(generation);

    final result = ApiResponse<Map<String, dynamic>>.fromJson(
      Map<String, dynamic>.from(response.data as Map),
      fromJsonT: (json) => Map<String, dynamic>.from(json as Map),
    );

    // Backend başarılı parola değişikliğinde refresh
    // token'ları iptal eder.
    //
    // Yerel oturumun temizlenmesi AuthProvider tarafından
    // ilgili oturum nesli kontrol edilerek gerçekleştirilir.

    return result;
  }

  // Kullanıcının ülke bilgisini günceller.
  Future<ApiResponse<Map<String, dynamic>>> updateCountryCode(
    String? countryCode,
  ) async {
    final generation = _authStorage.sessionGeneration;

    final options = await _getAuthenticatedOptions(generation);

    _authStorage.ensureCurrentGeneration(generation);

    final response = await _dio.patch(
      ApiConstants.updateCountryEndpoint,
      data: {'countryCode': countryCode},
      options: options,
    );

    _authStorage.ensureCurrentGeneration(generation);

    return ApiResponse<Map<String, dynamic>>.fromJson(
      Map<String, dynamic>.from(response.data as Map),
      fromJsonT: (json) => Map<String, dynamic>.from(json as Map),
    );
  }

  // Kullanıcı oturumunu kapatır.
  //
  // Yerel oturum, sunucu yanıtı beklenmeden geçersiz kılınır.
  // Böylece devam eden eski refresh işlemleri oturumu
  // yeniden oluşturamaz.
  Future<void> logout({
    bool forceSessionInvalidation = false,
    VoidCallback? onLocalSessionCleared,
  }) async {
    final generation = _authStorage.sessionGeneration;

    final refreshToken = await _authStorage.getRefreshToken();

    _authStorage.ensureCurrentGeneration(generation);

    final accessToken = await _authStorage.getAccessToken();

    _authStorage.ensureCurrentGeneration(generation);

    // Aktif bir oturum bulunmuyorsa gereksiz yere
    // oturum neslini artırma. Devam eden login varsa
    // token bulunmasa bile nesli geçersiz kıl.
    if (!forceSessionInvalidation &&
        refreshToken == null &&
        accessToken == null) {
      onLocalSessionCleared?.call();
      return;
    }

    // Önce yerel oturumu geçersiz kıl ve temizle.
    await _authStorage.clearSession(expectedGeneration: generation);

    if (_authStorage.isCurrentGeneration(generation + 1)) {
      onLocalSessionCleared?.call();
    }

    // Refresh token bulunmuyorsa sunucuya istek gönderilmez.
    if (refreshToken == null || refreshToken.isEmpty) {
      return;
    }

    // Logout isteği mevcut kullanıcı oturumundan bağımsızdır.
    final logoutDio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        validateStatus: (status) {
          return status != null && status < 500;
        },
      ),
    );

    try {
      final adapterFactory = logoutAdapterFactory;

      if (adapterFactory != null) {
        logoutDio.httpClientAdapter = adapterFactory();
      }

      final response = await logoutDio.post(
        ApiConstants.logoutEndpoint,
        data: {'refreshToken': refreshToken},
      );

      if (response.statusCode != 200 && response.statusCode != 401) {
        throw Exception('Sunucu oturumu kapatamadı. Yerel oturum kapatıldı.');
      }
    } finally {
      logoutDio.close();
    }

    // Yeni bir oturum açılmış olabileceğinden
    // burada tekrar clearSession çağrılmaz.
  }

  // Hesap silme doğrulama kodunu kayıtlı e-posta
  // adresine gönderir.
  Future<ApiResponse<Map<String, dynamic>>> requestAccountDeletionCode() {
    return _postMap(
      ApiConstants.requestAccountDeletionCodeEndpoint,
      <String, dynamic>{},
      authenticated: true,
    );
  }

  // Şifreli hesaplarda mevcut şifre,
  // şifresiz Google hesaplarında e-posta OTP kullanılır.
  Future<ApiResponse<Map<String, dynamic>>> deleteAccount({
    String? currentPassword,
    String? verificationCode,
  }) async {
    final generation = _authStorage.sessionGeneration;

    final userId = await _authStorage.getUserId();

    _authStorage.ensureCurrentGeneration(generation);

    final options = await _getAuthenticatedOptions(generation);

    _authStorage.ensureCurrentGeneration(generation);

    dynamic responseData;

    try {
      final response = await _dio.delete(
        ApiConstants.deleteAccountEndpoint,
        data: {
          'currentPassword': ?currentPassword,
          'verificationCode': ?verificationCode?.trim(),
        },
        options: options,
      );

      responseData = response.data;
    } on DioException catch (exception) {
      _authStorage.ensureCurrentGeneration(generation);

      responseData = exception.response?.data;

      if (responseData is! Map) rethrow;
    }

    _authStorage.ensureCurrentGeneration(generation);

    final result = ApiResponse<Map<String, dynamic>>.fromJson(
      Map<String, dynamic>.from(responseData as Map),
      fromJsonT: (json) => Map<String, dynamic>.from(json as Map),
    );

    if (result.success) {
      await _authStorage.clearSession(expectedGeneration: generation);

      if (userId != null) {
        try {
          await _cleanupDeletedGoogleSession(
            userId: userId,
            generation: generation,
          ).timeout(_googleCleanupTimeout);
        } on TimeoutException {
          debugPrint('Google session cleanup timed out.');
        } catch (_) {
          debugPrint('Google session cleanup failed.');
        }
      }
    }

    return result;
  }
}
