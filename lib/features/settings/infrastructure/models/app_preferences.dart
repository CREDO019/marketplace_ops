import 'package:marketplace_ops/core/localization/app_strings.dart';

enum AppThemePreference { light }

extension AppThemePreferenceX on AppThemePreference {
  String get displayName => AppStrings.t('Açık');

  static AppThemePreference fromString(String? value) {
    return AppThemePreference.light;
  }
}

class AppPreferences {
  const AppPreferences({
    required this.themePreference,
    required this.languageCode,
  });

  final AppThemePreference themePreference;
  final String languageCode;

  factory AppPreferences.defaults() {
    return const AppPreferences(
      themePreference: AppThemePreference.light,
      languageCode: 'tr',
    );
  }

  factory AppPreferences.fromJson(Map<String, dynamic> json) {
    return AppPreferences(
      themePreference: AppThemePreferenceX.fromString(
        json['themePreference'] as String? ??
            json['theme_preference'] as String?,
      ),
      languageCode: AppStrings.normalizeLanguageCode(
        json['languageCode'] as String? ??
            json['language_code'] as String? ??
            'tr',
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'themePreference': themePreference.name,
      'languageCode': languageCode,
    };
  }

  AppPreferences copyWith({
    AppThemePreference? themePreference,
    String? languageCode,
  }) {
    return AppPreferences(
      themePreference: themePreference ?? this.themePreference,
      languageCode: AppStrings.normalizeLanguageCode(
        languageCode ?? this.languageCode,
      ),
    );
  }
}
