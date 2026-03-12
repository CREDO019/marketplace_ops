import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/core/localization/app_strings.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/settings/application/settings_controller.dart';
import 'package:marketplace_ops/features/settings/infrastructure/device_security_service.dart';
import 'package:marketplace_ops/features/settings/infrastructure/models/security_preferences.dart';

enum AppLockReason { storedSession, resumedFromBackground }

class AppLockState {
  const AppLockState({
    this.preferences = const SecurityPreferences(
      biometricLock: false,
      twoFactorAuth: false,
      loginAlerts: true,
      maskSensitiveData: true,
      autoLockOnBackground: true,
      sessionTimeout: SecuritySessionTimeout.fifteenMinutes,
    ),
    this.isLocked = false,
    this.isAuthenticating = false,
    this.hasSession = false,
    this.lastBackgroundedAt,
    this.reason,
    this.errorMessage,
    this.deviceStatus,
  });

  final SecurityPreferences preferences;
  final bool isLocked;
  final bool isAuthenticating;
  final bool hasSession;
  final DateTime? lastBackgroundedAt;
  final AppLockReason? reason;
  final String? errorMessage;
  final DeviceSecurityStatus? deviceStatus;

  bool get isBiometricProtectionEnabled => preferences.biometricLock;

  String get reasonLabel {
    switch (reason) {
      case AppLockReason.resumedFromBackground:
        return AppStrings.t(
          'Uygulama arka plandan döndü. Devam etmek için biyometrik doğrulama gerekiyor.',
        );
      case AppLockReason.storedSession:
      case null:
        return AppStrings.t(
          'Kayıtlı oturum bulundu. Devam etmek için cihaz doğrulaması gerekiyor.',
        );
    }
  }

  AppLockState copyWith({
    SecurityPreferences? preferences,
    bool? isLocked,
    bool? isAuthenticating,
    bool? hasSession,
    DateTime? lastBackgroundedAt,
    bool clearBackgroundedAt = false,
    AppLockReason? reason,
    bool clearReason = false,
    String? errorMessage,
    bool clearError = false,
    DeviceSecurityStatus? deviceStatus,
  }) {
    return AppLockState(
      preferences: preferences ?? this.preferences,
      isLocked: isLocked ?? this.isLocked,
      isAuthenticating: isAuthenticating ?? this.isAuthenticating,
      hasSession: hasSession ?? this.hasSession,
      lastBackgroundedAt: clearBackgroundedAt
          ? null
          : (lastBackgroundedAt ?? this.lastBackgroundedAt),
      reason: clearReason ? null : (reason ?? this.reason),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      deviceStatus: deviceStatus ?? this.deviceStatus,
    );
  }
}

final appLockControllerProvider =
    StateNotifierProvider<AppLockController, AppLockState>((ref) {
      final service = ref.read(deviceSecurityServiceProvider);
      final controller = AppLockController(service);

      ref.listen<SettingsState>(settingsControllerProvider, (previous, next) {
        final preferences = next.securityPreferences;
        if (preferences != null) {
          controller.syncPreferences(preferences);
        }
      }, fireImmediately: true);

      ref.listen<AuthState>(authControllerProvider, (previous, next) {
        controller.handleAuthStateChanged(next.isLoggedIn);
      }, fireImmediately: true);

      return controller;
    });

class AppLockController extends StateNotifier<AppLockState> {
  AppLockController(this._deviceSecurityService) : super(const AppLockState()) {
    refreshDeviceStatus();
  }

  final DeviceSecurityService _deviceSecurityService;

  Future<void> refreshDeviceStatus() async {
    try {
      final status = await _deviceSecurityService.checkAvailability();
      state = state.copyWith(deviceStatus: status, clearError: true);
    } catch (e) {
      state = state.copyWith(
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void syncPreferences(SecurityPreferences preferences) {
    final shouldClearLock = !preferences.biometricLock;
    state = state.copyWith(
      preferences: preferences,
      isLocked: shouldClearLock ? false : state.isLocked,
      clearReason: shouldClearLock,
      clearError: shouldClearLock,
      clearBackgroundedAt: shouldClearLock,
    );
  }

  void handleAuthStateChanged(bool hasSession) {
    if (hasSession == state.hasSession) return;

    if (!hasSession) {
      state = state.copyWith(
        hasSession: false,
        isLocked: false,
        isAuthenticating: false,
        clearBackgroundedAt: true,
        clearReason: true,
        clearError: true,
      );
      return;
    }

    state = state.copyWith(hasSession: true, clearError: true);
  }

  void armForStoredSession() {
    if (!_canProtectSession) return;

    state = state.copyWith(
      isLocked: true,
      reason: AppLockReason.storedSession,
      clearError: true,
      clearBackgroundedAt: true,
    );
  }

  void onAppBackgrounded() {
    if (!_canProtectSession || state.isAuthenticating) return;

    state = state.copyWith(
      lastBackgroundedAt: DateTime.now(),
      clearError: true,
    );
  }

  void onAppResumed() {
    if (!_canProtectSession || state.isAuthenticating) return;

    final backgroundedAt = state.lastBackgroundedAt;
    if (backgroundedAt == null) return;

    final elapsed = DateTime.now().difference(backgroundedAt);
    final timeout = state.preferences.sessionTimeout.duration;
    final timedOut = timeout == Duration.zero || elapsed >= timeout;

    if (state.preferences.autoLockOnBackground || timedOut) {
      state = state.copyWith(
        isLocked: true,
        reason: AppLockReason.resumedFromBackground,
        clearBackgroundedAt: true,
        clearError: true,
      );
      return;
    }

    state = state.copyWith(clearBackgroundedAt: true, clearError: true);
  }

  Future<bool> unlock() async {
    if (!_canProtectSession) {
      state = state.copyWith(
        isLocked: false,
        clearReason: true,
        clearError: true,
        clearBackgroundedAt: true,
      );
      return true;
    }

    state = state.copyWith(isAuthenticating: true, clearError: true);

    try {
      final success = await _deviceSecurityService.authenticate(
        reason: 'Marketplace Ops uygulamasını açmak için kimliğini doğrula.',
      );

      if (success) {
        state = state.copyWith(
          isAuthenticating: false,
          isLocked: false,
          clearReason: true,
          clearError: true,
          clearBackgroundedAt: true,
        );
        return true;
      }

      state = state.copyWith(
        isAuthenticating: false,
        errorMessage: AppStrings.t('Doğrulama iptal edildi.'),
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isAuthenticating: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  bool get _canProtectSession =>
      state.hasSession && state.preferences.biometricLock;
}
