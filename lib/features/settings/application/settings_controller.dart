import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/features/settings/infrastructure/models/app_preferences.dart';
import 'package:marketplace_ops/features/settings/infrastructure/models/company_settings.dart';
import 'package:marketplace_ops/features/settings/infrastructure/models/notification_settings.dart';
import 'package:marketplace_ops/features/settings/infrastructure/models/security_preferences.dart';
import 'package:marketplace_ops/features/settings/infrastructure/settings_repository.dart';
import 'package:marketplace_ops/shared/network/api_client_provider.dart';

class SettingsState {
  final bool isLoading;
  final CompanySettings? companySettings;
  final NotificationSettings? notificationSettings;
  final AppPreferences? appPreferences;
  final SecurityPreferences? securityPreferences;
  final String? errorMessage;
  final bool isSaving;
  final bool isNotificationsLoading;
  final bool isNotificationSaving;
  final bool isAppPreferencesLoading;
  final bool isAppPreferencesSaving;
  final bool isSecurityLoading;
  final bool isSecuritySaving;

  const SettingsState({
    this.isLoading = false,
    this.companySettings,
    this.notificationSettings,
    this.appPreferences,
    this.securityPreferences,
    this.errorMessage,
    this.isSaving = false,
    this.isNotificationsLoading = false,
    this.isNotificationSaving = false,
    this.isAppPreferencesLoading = false,
    this.isAppPreferencesSaving = false,
    this.isSecurityLoading = false,
    this.isSecuritySaving = false,
  });

  SettingsState copyWith({
    bool? isLoading,
    CompanySettings? companySettings,
    NotificationSettings? notificationSettings,
    AppPreferences? appPreferences,
    SecurityPreferences? securityPreferences,
    String? errorMessage,
    bool? isSaving,
    bool? isNotificationsLoading,
    bool? isNotificationSaving,
    bool? isAppPreferencesLoading,
    bool? isAppPreferencesSaving,
    bool? isSecurityLoading,
    bool? isSecuritySaving,
  }) {
    return SettingsState(
      isLoading: isLoading ?? this.isLoading,
      companySettings: companySettings ?? this.companySettings,
      notificationSettings: notificationSettings ?? this.notificationSettings,
      appPreferences: appPreferences ?? this.appPreferences,
      securityPreferences: securityPreferences ?? this.securityPreferences,
      errorMessage: errorMessage,
      isSaving: isSaving ?? this.isSaving,
      isNotificationsLoading:
          isNotificationsLoading ?? this.isNotificationsLoading,
      isNotificationSaving: isNotificationSaving ?? this.isNotificationSaving,
      isAppPreferencesLoading:
          isAppPreferencesLoading ?? this.isAppPreferencesLoading,
      isAppPreferencesSaving:
          isAppPreferencesSaving ?? this.isAppPreferencesSaving,
      isSecurityLoading: isSecurityLoading ?? this.isSecurityLoading,
      isSecuritySaving: isSecuritySaving ?? this.isSecuritySaving,
    );
  }

  factory SettingsState.initial() => const SettingsState();
}

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final client = ref.read(apiClientProvider);
  return SettingsRepository(client);
});

final settingsControllerProvider =
    StateNotifierProvider<SettingsController, SettingsState>((ref) {
      final repo = ref.read(settingsRepositoryProvider);
      return SettingsController(repo)
        ..loadAppPreferences()
        ..loadSecurityPreferences();
    });

class SettingsController extends StateNotifier<SettingsState> {
  final SettingsRepository _repository;

  SettingsController(this._repository) : super(SettingsState.initial());

  Future<void> loadCompanySettings({bool force = false}) async {
    if (!force && state.companySettings != null) return;

    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final settings = await _repository.fetchCompanySettings();
      state = state.copyWith(isLoading: false, companySettings: settings);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<bool> saveCompanySettings(CompanySettings settings) async {
    state = state.copyWith(isSaving: true, errorMessage: null);
    try {
      final saved = await _repository.saveCompanySettings(settings);
      state = state.copyWith(isSaving: false, companySettings: saved);
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<void> loadNotificationSettings({bool force = false}) async {
    if (!force && state.notificationSettings != null) return;

    state = state.copyWith(isNotificationsLoading: true, errorMessage: null);
    try {
      final settings = await _repository.fetchNotificationSettings();
      state = state.copyWith(
        isNotificationsLoading: false,
        notificationSettings: settings,
      );
    } catch (e) {
      state = state.copyWith(
        isNotificationsLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  Future<bool> saveNotificationSettings(NotificationSettings settings) async {
    state = state.copyWith(isNotificationSaving: true, errorMessage: null);
    try {
      final saved = await _repository.saveNotificationSettings(settings);
      state = state.copyWith(
        isNotificationSaving: false,
        notificationSettings: saved,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isNotificationSaving: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  Future<void> loadAppPreferences({bool force = false}) async {
    if (!force && state.appPreferences != null) return;

    state = state.copyWith(isAppPreferencesLoading: true, errorMessage: null);
    try {
      final preferences = await _repository.fetchAppPreferences();
      state = state.copyWith(
        isAppPreferencesLoading: false,
        appPreferences: preferences,
      );
    } catch (e) {
      state = state.copyWith(
        isAppPreferencesLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  Future<bool> saveAppPreferences(AppPreferences preferences) async {
    state = state.copyWith(isAppPreferencesSaving: true, errorMessage: null);
    try {
      final saved = await _repository.saveAppPreferences(preferences);
      state = state.copyWith(
        isAppPreferencesSaving: false,
        appPreferences: saved,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isAppPreferencesSaving: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  Future<void> loadSecurityPreferences({bool force = false}) async {
    if (!force && state.securityPreferences != null) return;

    state = state.copyWith(isSecurityLoading: true, errorMessage: null);
    try {
      final preferences = await _repository.fetchSecurityPreferences();
      state = state.copyWith(
        isSecurityLoading: false,
        securityPreferences: preferences,
      );
    } catch (e) {
      state = state.copyWith(
        isSecurityLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  Future<bool> saveSecurityPreferences(SecurityPreferences preferences) async {
    state = state.copyWith(isSecuritySaving: true, errorMessage: null);
    try {
      final saved = await _repository.saveSecurityPreferences(preferences);
      state = state.copyWith(
        isSecuritySaving: false,
        securityPreferences: saved,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSecuritySaving: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }
}
