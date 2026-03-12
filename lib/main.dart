// lib/main.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/app_config.dart';
import 'core/localization/app_strings.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/application/settings_controller.dart';
import 'features/settings/presentation/app_security_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR', null);
  await initializeDateFormatting('en_US', null);
  await _initializeSupabase();

  // ✅ Flutter hatalarını konsola yazdır
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('🔴 [Flutter Error] ${details.exception}');
    debugPrint('📍 Stack:');
    debugPrint('${details.stack}');
  };

  runApp(const ProviderScope(child: MyApp()));
}

Future<void> _initializeSupabase() async {
  if (!AppConfig.useSupabaseAuth) return;
  if (!AppConfig.isSupabaseConfigured) {
    if (kDebugMode) {
      print(
        '🟡 [Supabase] Konfigürasyon eksik. '
        '--dart-define-from-file=env/supabase.local.json ile başlatın.',
      );
    }
    return;
  }

  try {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
      debug: kDebugMode,
    );
  } catch (e) {
    if (kDebugMode) {
      print('🔴 [Supabase Init Error] $e');
    }
  }
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appTheme = AppTheme();
    final settingsState = ref.watch(settingsControllerProvider);
    final languageCode = AppStrings.normalizeLanguageCode(
      settingsState.appPreferences?.languageCode,
    );
    AppStrings.setLanguage(languageCode);
    Intl.defaultLocale = AppStrings.dateLocale;

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Marketplace Ops',
      theme: appTheme.lightTheme,
      locale: AppStrings.locale,
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return AppSecurityGate(child: child ?? const SizedBox.shrink());
      },
      routerConfig: AppRouter.router,
    );
  }
}
