// lib/features/auth/infrastructure/models/login_response.dart
class LoginResponse {
  final String token;
  final bool onboardingDone;
  final String? userName;
  final String? userEmail;
  final String? userRole;

  LoginResponse({
    required this.token,
    required this.onboardingDone,
    this.userName,
    this.userEmail,
    this.userRole,
  });
  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    // token'ı her türlü stringe çevir
    final token = json['token']?.toString() ?? '';

    // onboardingDone boş/geçersizse false olsun
    final onboardingDone = _parseBool(json['onboardingDone']);

    // userName hem kökten hem user.name'den gelebilir
    String? name = _parseName(json);

    String? email;
    String? role = _parseRole(json);
    final user = json['user'];
    if (user is Map<String, dynamic>) {
      name = _parseName(user) ?? name;
      email = user['email']?.toString();
      role = _parseRole(user) ?? role;
    }

    return LoginResponse(
      token: token,
      onboardingDone: onboardingDone,
      userName: name,
      userEmail: email,
      userRole: role,
    );
  }

  /// PHP'den gelebilecek farklı tipleri bozmadan bool'a çevirmek için:
  /// true / false, 1 / 0, "1"/"0", "true"/"false"
  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final v = value.toLowerCase().trim();
      return v == '1' || v == 'true' || v == 'yes';
    }
    return false;
  }

  static String? _parseName(Map<String, dynamic> map) {
    final directName =
        map['userName'] ?? map['name'] ?? map['fullName'] ?? map['full_name'];
    if (directName != null && directName.toString().trim().isNotEmpty) {
      return directName.toString();
    }
    final first = map['firstName'] ?? map['first_name'];
    final last = map['lastName'] ?? map['last_name'];
    if (first != null || last != null) {
      return '${(first ?? '').toString()} ${(last ?? '').toString()}'.trim();
    }
    return null;
  }

  static String? _parseRole(Map<String, dynamic> map) {
    final directRole =
        map['userRole'] ?? map['role'] ?? map['appRole'] ?? map['app_role'];
    if (directRole != null && directRole.toString().trim().isNotEmpty) {
      return directRole.toString().trim();
    }
    return null;
  }
}
