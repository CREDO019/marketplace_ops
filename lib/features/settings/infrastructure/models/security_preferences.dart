import 'package:marketplace_ops/core/localization/app_strings.dart';

enum SecuritySessionTimeout { immediate, fiveMinutes, fifteenMinutes, oneHour }

extension SecuritySessionTimeoutX on SecuritySessionTimeout {
  String get displayName {
    switch (this) {
      case SecuritySessionTimeout.immediate:
        return AppStrings.t('Hemen');
      case SecuritySessionTimeout.fiveMinutes:
        return AppStrings.t('5 dakika');
      case SecuritySessionTimeout.fifteenMinutes:
        return AppStrings.t('15 dakika');
      case SecuritySessionTimeout.oneHour:
        return AppStrings.t('1 saat');
    }
  }

  static SecuritySessionTimeout fromString(String? value) {
    switch ((value ?? '').toLowerCase()) {
      case 'immediate':
        return SecuritySessionTimeout.immediate;
      case 'fiveminutes':
      case 'five_minutes':
        return SecuritySessionTimeout.fiveMinutes;
      case 'onehour':
      case 'one_hour':
        return SecuritySessionTimeout.oneHour;
      case 'fifteenminutes':
      case 'fifteen_minutes':
      default:
        return SecuritySessionTimeout.fifteenMinutes;
    }
  }

  Duration get duration {
    switch (this) {
      case SecuritySessionTimeout.immediate:
        return Duration.zero;
      case SecuritySessionTimeout.fiveMinutes:
        return const Duration(minutes: 5);
      case SecuritySessionTimeout.fifteenMinutes:
        return const Duration(minutes: 15);
      case SecuritySessionTimeout.oneHour:
        return const Duration(hours: 1);
    }
  }
}

class SecurityPreferences {
  const SecurityPreferences({
    required this.biometricLock,
    required this.twoFactorAuth,
    required this.loginAlerts,
    required this.maskSensitiveData,
    required this.autoLockOnBackground,
    required this.sessionTimeout,
  });

  final bool biometricLock;
  final bool twoFactorAuth;
  final bool loginAlerts;
  final bool maskSensitiveData;
  final bool autoLockOnBackground;
  final SecuritySessionTimeout sessionTimeout;

  factory SecurityPreferences.defaults() {
    return const SecurityPreferences(
      biometricLock: false,
      twoFactorAuth: false,
      loginAlerts: true,
      maskSensitiveData: true,
      autoLockOnBackground: true,
      sessionTimeout: SecuritySessionTimeout.fifteenMinutes,
    );
  }

  factory SecurityPreferences.fromJson(Map<String, dynamic> json) {
    bool pickBool(List<String> keys, bool fallback) {
      for (final key in keys) {
        final value = json[key];
        if (value is bool) return value;
        if (value is num) return value != 0;
      }
      return fallback;
    }

    final defaults = SecurityPreferences.defaults();

    return SecurityPreferences(
      biometricLock: pickBool([
        'biometricLock',
        'biometric_lock',
      ], defaults.biometricLock),
      twoFactorAuth: pickBool([
        'twoFactorAuth',
        'two_factor_auth',
      ], defaults.twoFactorAuth),
      loginAlerts: pickBool([
        'loginAlerts',
        'login_alerts',
      ], defaults.loginAlerts),
      maskSensitiveData: pickBool([
        'maskSensitiveData',
        'mask_sensitive_data',
      ], defaults.maskSensitiveData),
      autoLockOnBackground: pickBool([
        'autoLockOnBackground',
        'auto_lock_on_background',
      ], defaults.autoLockOnBackground),
      sessionTimeout: SecuritySessionTimeoutX.fromString(
        json['sessionTimeout'] as String? ?? json['session_timeout'] as String?,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'biometricLock': biometricLock,
      'twoFactorAuth': twoFactorAuth,
      'loginAlerts': loginAlerts,
      'maskSensitiveData': maskSensitiveData,
      'autoLockOnBackground': autoLockOnBackground,
      'sessionTimeout': sessionTimeout.name,
    };
  }

  SecurityPreferences copyWith({
    bool? biometricLock,
    bool? twoFactorAuth,
    bool? loginAlerts,
    bool? maskSensitiveData,
    bool? autoLockOnBackground,
    SecuritySessionTimeout? sessionTimeout,
  }) {
    return SecurityPreferences(
      biometricLock: biometricLock ?? this.biometricLock,
      twoFactorAuth: twoFactorAuth ?? this.twoFactorAuth,
      loginAlerts: loginAlerts ?? this.loginAlerts,
      maskSensitiveData: maskSensitiveData ?? this.maskSensitiveData,
      autoLockOnBackground: autoLockOnBackground ?? this.autoLockOnBackground,
      sessionTimeout: sessionTimeout ?? this.sessionTimeout,
    );
  }
}
