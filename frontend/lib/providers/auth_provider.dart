import 'package:flutter/foundation.dart';

import '../core/constants/country_catalog.dart';
import '../core/models/api_response.dart';
import '../core/storage/auth_storage.dart';
import '../features/auth/models/auth_response.dart';
import '../features/auth/services/auth_api_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthApiService? authApiService})
    : _authApiService = authApiService ?? AuthApiService(),
      _authStorage = AuthStorage.instance {
    AuthStorage.onSessionExpired = _handleSessionExpired;
  }

  final AuthApiService _authApiService;
  final AuthStorage _authStorage;

  // Oturum durumu.
  bool _isLoggedIn = false;
  bool _isLoading = false;

  // Eş zamanlı loading işlemlerinin sayısı.
  int _loadingOperations = 0;

  // Provider dispose edildikten sonra bildirim gönderilmesini önler.
  bool _isDisposed = false;

  // Oturum başlatma işleminin tekrar çalışmasını önler.
  Future<void>? _initializationFuture;

  // Aynı oturuma ait eş zamanlı logout işlemlerini birleştirir.
  final Map<int, Future<void>> _logoutOperations = {};

  // Devam eden giriş işleminin oturum nesli.
  int? _pendingLoginGeneration;

  // Kullanıcı bilgileri.
  int? _userId;
  String? _username;
  String? _email;
  String? _firstName;
  String? _lastName;
  String? _countryCode;
  bool _hasPassword = false;
  bool _hasGoogleAccount = false;
  bool _emailVerified = false;

  // Dışarıya açılan değişkenler.
  bool get isLoggedIn => _isLoggedIn;
  bool get isLoading => _isLoading;

  int get sessionGeneration => _authStorage.sessionGeneration;

  int? get userId => _userId;
  String? get username => _username;
  String? get email => _email;
  String? get firstName => _firstName;
  String? get lastName => _lastName;
  String? get countryCode => _countryCode;
  bool get hasPassword => _hasPassword;
  bool get hasGoogleAccount => _hasGoogleAccount;
  bool get emailVerified => _emailVerified;

  // Provider'ın ve ilgili oturumun hâlâ geçerli
  // olup olmadığını kontrol eder.
  bool _isCurrentSession(int generation) {
    return !_isDisposed && _authStorage.isCurrentGeneration(generation);
  }

  void _ensureCurrentSession(int generation) {
    if (!_isCurrentSession(generation)) {
      throw StateError('AUTH_SESSION_CHANGED');
    }
  }

  // Dispose edilmiş Provider üzerinden bildirim gönderilmez.
  void _notifySafely() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  // Uygulama açıldığında mevcut oturumu kontrol eder.
  // Birden fazla çağrıda aynı başlatma işlemini kullanır.
  Future<void> initialize() {
    if (_isDisposed) {
      return Future<void>.value();
    }

    return _initializationFuture ??= _initializeSession();
  }

  Future<void> _initializeSession() async {
    final generation = _authStorage.sessionGeneration;

    try {
      await _loadSession(generation);
    } catch (_) {
      // Eski oturuma ait başlatma işlemi yeni oturumun
      // initialization durumunu değiştiremez.
      if (_isCurrentSession(generation)) {
        _initializationFuture = null;
        rethrow;
      }
    }
  }

  Future<void> _loadSession(int generation) async {
    if (!_isCurrentSession(generation)) return;

    final token = await _authStorage.getAccessToken();

    if (!_isCurrentSession(generation)) return;

    if (token == null || token.isEmpty) {
      _clearUserData();
      _notifySafely();
      return;
    }

    final userId = await _authStorage.getUserId();

    if (!_isCurrentSession(generation)) return;

    final username = await _authStorage.getUsername();

    if (!_isCurrentSession(generation)) return;

    final email = await _authStorage.getEmail();

    if (!_isCurrentSession(generation)) return;

    final firstName = await _authStorage.getFirstName();

    if (!_isCurrentSession(generation)) return;

    final lastName = await _authStorage.getLastName();

    if (!_isCurrentSession(generation)) return;

    final countryCode = await _authStorage.getCountryCode();

    if (!_isCurrentSession(generation)) return;

    final hasPassword = await _authStorage.getHasPassword();

    if (!_isCurrentSession(generation)) return;

    final hasGoogleAccount = await _authStorage.getHasGoogleAccount();

    if (!_isCurrentSession(generation)) return;

    final emailVerified = await _authStorage.getEmailVerified();

    if (!_isCurrentSession(generation)) return;

    _isLoggedIn = true;
    _userId = userId;
    _username = username;
    _email = email;
    _firstName = firstName;
    _lastName = lastName;
    _countryCode = CountryCatalog.normalize(countryCode);
    _hasPassword = hasPassword;
    _hasGoogleAccount = hasGoogleAccount;
    _emailVerified = emailVerified;

    _notifySafely();
  }

  // Yalnızca geçerli oturumun sona erme bildirimi işlenir.
  Future<void> _handleSessionExpired(int generation) async {
    if (!_isCurrentSession(generation)) return;

    _initializationFuture = null;

    _clearUserData();
    _notifySafely();
  }

  // Yeni giriş işlemi için önceki oturumu geçersiz kılar.
  Future<int> _beginSessionChange() async {
    if (_isDisposed) {
      throw StateError('AUTH_PROVIDER_DISPOSED');
    }

    final operation = _authStorage.beginSessionChange();
    final generation = _authStorage.sessionGeneration;

    _pendingLoginGeneration = generation;
    _initializationFuture = null;
    _clearUserData();
    _notifySafely();

    try {
      final result = await operation;
      _ensureCurrentSession(result);
      return result;
    } catch (_) {
      if (_pendingLoginGeneration == generation) {
        _pendingLoginGeneration = null;
      }
      rethrow;
    }
  }

  // Normal ve Google giriş işlemlerinin ortak oturum yönetimi.
  Future<ApiResponse<AuthResponse>> _performLogin(
    Future<ApiResponse<AuthResponse>> Function(int generation) action,
  ) {
    return _withLoading(() async {
      final generation = await _beginSessionChange();
      try {
        final result = await action(generation);
        _ensureCurrentSession(generation);
        if (result.success && result.data != null) {
          await _loadSession(generation);
        }
        _ensureCurrentSession(generation);
        return result;
      } finally {
        if (_pendingLoginGeneration == generation) {
          _pendingLoginGeneration = null;
        }
      }
    });
  }

  // Kullanıcının ülke bilgisini günceller.
  Future<ApiResponse<Map<String, dynamic>>> updateCountryCode(
    String? countryCode,
  ) async {
    final generation = _authStorage.sessionGeneration;

    _ensureCurrentSession(generation);

    if (!_isLoggedIn) {
      throw StateError('AUTH_REQUIRED');
    }

    final normalized = CountryCatalog.normalize(countryCode);

    if (normalized == null) {
      throw ArgumentError.value(
        countryCode,
        'countryCode',
        'Invalid country code',
      );
    }

    final result = await _authApiService.updateCountryCode(normalized);

    _ensureCurrentSession(generation);

    if (result.success) {
      await _authStorage.updateCountryCode(
        normalized,
        expectedGeneration: generation,
      );

      _ensureCurrentSession(generation);

      _countryCode = normalized;

      _notifySafely();
    }

    return result;
  }

  // Mevcut kullanıcı hesabına Google hesabı bağlar.

  Future<ApiResponse<Map<String, dynamic>>> linkGoogleAccount({
    required String currentPassword,
  }) async {
    final generation = _authStorage.sessionGeneration;

    _ensureCurrentSession(generation);

    final result = await _authApiService.linkGoogleAccount(
      currentPassword: currentPassword,
    );

    _ensureCurrentSession(generation);

    if (result.success && _isLoggedIn) {
      await _authStorage.updateEmailVerified(
        true,
        expectedGeneration: generation,
      );

      _ensureCurrentSession(generation);

      await _authStorage.updateHasGoogleAccount(
        true,
        expectedGeneration: generation,
      );

      _ensureCurrentSession(generation);

      _emailVerified = true;
      _hasGoogleAccount = true;

      _notifySafely();
    }

    return result;
  }

  // Ortak loading yönetimi.
  // Bir işlem tamamlandığında diğer işlemler devam ediyorsa
  // loading durumu kapatılmaz.
  Future<T> _withLoading<T>(Future<T> Function() action) async {
    if (_isDisposed) {
      throw StateError('AUTH_PROVIDER_DISPOSED');
    }

    _loadingOperations++;

    _isLoading = true;
    _notifySafely();

    try {
      return await action();
    } finally {
      if (_loadingOperations > 0) {
        _loadingOperations--;
      }

      _isLoading = _loadingOperations > 0;

      _notifySafely();
    }
  }

  // E-posta ve şifre ile giriş.
  Future<ApiResponse<AuthResponse>> login({
    required String email,
    required String password,
  }) {
    return _performLogin(
      (generation) => _authApiService.login(
        email: email,
        password: password,
        expectedGeneration: generation,
      ),
    );
  }

  // Yeni kullanıcı kaydı.
  Future<ApiResponse<Map<String, dynamic>>> register({
    required String username,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    String? countryCode,
  }) {
    return _withLoading(() async {
      final generation = _authStorage.sessionGeneration;

      final result = await _authApiService.register(
        username: username,
        firstName: firstName,
        lastName: lastName,
        email: email,
        password: password,
        countryCode: countryCode,
      );

      _ensureCurrentSession(generation);

      return result;
    });
  }

  // E-posta doğrulama işlemi.

  // E-posta doğrulama kodunu tekrar gönderir.

  Future<ApiResponse<Map<String, dynamic>>> verifyRegistration({
    required String verificationTicket,
    required String code,
  }) {
    return _withLoading(() async {
      final generation = _authStorage.sessionGeneration;

      final result = await _authApiService.verifyRegistration(
        verificationTicket: verificationTicket,
        code: code,
      );

      _ensureCurrentSession(generation);
      return result;
    });
  }

  Future<ApiResponse<Map<String, dynamic>>> resendRegistrationVerification({
    required String verificationTicket,
  }) {
    return _withLoading(() async {
      final generation = _authStorage.sessionGeneration;

      final result = await _authApiService.resendRegistrationVerification(
        verificationTicket: verificationTicket,
      );

      _ensureCurrentSession(generation);
      return result;
    });
  }

  Future<ApiResponse<Map<String, dynamic>>> requestLegacyVerification({
    required String email,
    required String password,
  }) {
    return _withLoading(() async {
      final generation = _authStorage.sessionGeneration;

      final result = await _authApiService.requestLegacyVerification(
        email: email,
        password: password,
      );

      _ensureCurrentSession(generation);
      return result;
    });
  }

  Future<ApiResponse<Map<String, dynamic>>> confirmLegacyVerification({
    required String email,
    required String password,
    required String code,
  }) {
    return _withLoading(() async {
      final generation = _authStorage.sessionGeneration;

      final result = await _authApiService.confirmLegacyVerification(
        email: email,
        password: password,
        code: code,
      );

      _ensureCurrentSession(generation);
      return result;
    });
  }

  Future<ApiResponse<Map<String, dynamic>>> requestEmailChange({
    required String newEmail,
    required String currentPassword,
  }) {
    return _withLoading(() async {
      final generation = _authStorage.sessionGeneration;

      _ensureCurrentSession(generation);

      final result = await _authApiService.requestEmailChange(
        newEmail: newEmail,
        currentPassword: currentPassword,
      );

      _ensureCurrentSession(generation);
      return result;
    });
  }

  Future<ApiResponse<Map<String, dynamic>>> confirmEmailChange({
    required String newEmail,
    required String currentPassword,
    required String code,
  }) {
    return _withLoading(() async {
      final generation = _authStorage.sessionGeneration;

      _ensureCurrentSession(generation);

      final result = await _authApiService.confirmEmailChange(
        newEmail: newEmail,
        currentPassword: currentPassword,
        code: code,
      );

      _ensureCurrentSession(generation);

      if (result.success) {
        final operation = _authStorage.clearSession(
          expectedGeneration: generation,
        );

        _initializationFuture = null;

        _clearUserData();
        _notifySafely();

        await operation;
      }

      return result;
    });
  }

  Future<ApiResponse<Map<String, dynamic>>> requestPasswordReset({
    required String email,
  }) => _withLoading(() => _authApiService.requestPasswordReset(email: email));

  Future<ApiResponse<Map<String, dynamic>>> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) => _withLoading(
    () => _authApiService.resetPassword(
      email: email,
      code: code,
      newPassword: newPassword,
    ),
  );

  // Google ile giriş.
  Future<ApiResponse<AuthResponse>> loginWithGoogle() {
    return _performLogin(
      (generation) =>
          _authApiService.loginWithGoogle(expectedGeneration: generation),
    );
  }

  // Google hesabı için ilk şifreyi belirleme.
  Future<ApiResponse<Map<String, dynamic>>> setPassword({
    required String newPassword,
  }) {
    return _withLoading(() async {
      final generation = _authStorage.sessionGeneration;

      _ensureCurrentSession(generation);

      final result = await _authApiService.setPassword(
        newPassword: newPassword,
      );

      _ensureCurrentSession(generation);

      if (result.success) {
        // Güvenli depolama AuthApiService tarafından güncellendi.
        // Burada yalnızca Provider state'i güncellenir.
        _hasPassword = true;

        _notifySafely();
      }

      return result;
    });
  }

  // Mevcut şifreyi değiştirme.
  Future<ApiResponse<Map<String, dynamic>>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _withLoading(() async {
      final generation = _authStorage.sessionGeneration;

      _ensureCurrentSession(generation);

      final result = await _authApiService.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );

      _ensureCurrentSession(generation);

      if (result.success) {
        // Backend bütün refresh token'ları iptal etti.
        // Yalnızca parola değişikliğinin yapıldığı oturum temizlenir.
        final operation = _authStorage.clearSession(
          expectedGeneration: generation,
        );

        _initializationFuture = null;

        _clearUserData();
        _notifySafely();

        await operation;
      }

      return result;
    });
  }

  // Oturumu kapatma.
  Future<void> logout() {
    final generation = _authStorage.sessionGeneration;

    _ensureCurrentSession(generation);

    // Aynı nesle ait devam eden logout işlemini kullan.
    final existingOperation = _logoutOperations[generation];

    if (existingOperation != null) {
      return existingOperation;
    }

    final hasPendingLogin = _pendingLoginGeneration == generation;
    final operation = _performLogout(
      generation,
      hasPendingLogin: hasPendingLogin,
    );

    _logoutOperations[generation] = operation;

    return operation;
  }

  // Hesap silme doğrulama kodunu kullanıcının
  // kayıtlı e-posta adresine gönderir.
  Future<ApiResponse<Map<String, dynamic>>> requestAccountDeletionCode() {
    return _withLoading(() async {
      final generation = _authStorage.sessionGeneration;

      _ensureCurrentSession(generation);

      if (!_isLoggedIn) {
        throw StateError('AUTH_REQUIRED');
      }

      final result = await _authApiService.requestAccountDeletionCode();

      _ensureCurrentSession(generation);

      return result;
    });
  }

  // Kullanıcının hesabını mevcut şifre veya
  // e-posta doğrulama kodu ile siler.
  Future<ApiResponse<Map<String, dynamic>>> deleteAccount({
    String? currentPassword,
    String? verificationCode,
  }) {
    return _withLoading(() async {
      final generation = _authStorage.sessionGeneration;

      _ensureCurrentSession(generation);

      if (!_isLoggedIn) {
        throw StateError('AUTH_REQUIRED');
      }

      final result = await _authApiService.deleteAccount(
        currentPassword: currentPassword,
        verificationCode: verificationCode,
      );

      if (result.success) {
        // AuthApiService başarılı hesap silme işleminden
        // sonra oturumu temizler ve nesli bir artırır.
        // Bu sırada açılmış yeni bir oturuma dokunulmaz.
        if (_isCurrentSession(generation + 1)) {
          _initializationFuture = null;

          _clearUserData();
          _notifySafely();
        }
      } else {
        _ensureCurrentSession(generation);
      }

      return result;
    });
  }

  Future<void> _performLogout(
    int generation, {
    required bool hasPendingLogin,
  }) async {
    try {
      await _withLoading(() async {
        _ensureCurrentSession(generation);

        try {
          await _authApiService.logout(
            forceSessionInvalidation: hasPendingLogin,
            onLocalSessionCleared: () {
              final currentGeneration = _authStorage.sessionGeneration;

              if (!_isCurrentSession(currentGeneration)) {
                return;
              }

              // Oturum bulunmadığında nesil değişmez.
              // Aktif oturum temizlendiğinde bir kez artar.
              if (currentGeneration != generation &&
                  currentGeneration != generation + 1) {
                return;
              }

              if (_pendingLoginGeneration == generation) {
                _pendingLoginGeneration = null;
              }

              _initializationFuture = null;

              _clearUserData();
              _notifySafely();
            },
          );
        } finally {
          final currentGeneration = _authStorage.sessionGeneration;

          if (_isCurrentSession(currentGeneration) &&
              currentGeneration == generation + 1) {
            final token = await _authStorage.getAccessToken();

            if (_isCurrentSession(currentGeneration) && token == null) {
              _initializationFuture = null;

              _clearUserData();
              _notifySafely();
            }
          }
        }
      });
    } finally {
      _logoutOperations.remove(generation);
    }
  }

  // Kullanıcı bilgilerini bellekte temizler.
  void _clearUserData() {
    _isLoggedIn = false;
    _userId = null;
    _username = null;
    _email = null;
    _firstName = null;
    _lastName = null;
    _countryCode = null;
    _hasPassword = false;
    _hasGoogleAccount = false;
    _emailVerified = false;
  }

  @override
  void dispose() {
    _isDisposed = true;

    // Başka bir Provider tarafından atanmış callback silinmez.
    if (AuthStorage.onSessionExpired == _handleSessionExpired) {
      AuthStorage.onSessionExpired = null;
    }

    super.dispose();
  }
}
