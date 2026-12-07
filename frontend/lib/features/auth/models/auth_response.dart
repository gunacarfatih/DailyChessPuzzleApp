class AuthResponse {
  final int userId;
  final String username;
  final String email;
  final String? firstName;
  final String? lastName;
  final String? countryCode;
  final bool hasPassword;
  final bool hasGoogleAccount;
  final bool emailVerified;
  final String accessToken;
  final String? refreshToken;
  final DateTime expiresAtUtc;
  final DateTime? refreshTokenExpiresAtUtc;

  const AuthResponse({
    required this.userId,
    required this.username,
    required this.email,
    this.firstName,
    this.lastName,
    this.countryCode,
    this.hasPassword = false,
    this.hasGoogleAccount = false,
    this.emailVerified = false,
    required this.accessToken,
    this.refreshToken,
    required this.expiresAtUtc,
    this.refreshTokenExpiresAtUtc,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      userId: (json['userId'] as num).toInt(),
      username: json['username']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      firstName: json['firstName']?.toString(),
      lastName: json['lastName']?.toString(),
      countryCode: json['countryCode']?.toString(),
      hasPassword: json['hasPassword'] == true,
      hasGoogleAccount: json['hasGoogleAccount'] == true,
      emailVerified: json['emailVerified'] == true,
      accessToken: json['accessToken']?.toString() ?? '',
      refreshToken: json['refreshToken']?.toString(),
      expiresAtUtc: DateTime.parse(json['expiresAtUtc'].toString()).toUtc(),
      refreshTokenExpiresAtUtc: json['refreshTokenExpiresAtUtc'] == null
          ? null
          : DateTime.parse(json['refreshTokenExpiresAtUtc'].toString()).toUtc(),
    );
  }
}
