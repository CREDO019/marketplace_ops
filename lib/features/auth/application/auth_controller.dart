// lib/features/auth/application/auth_controller.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/core/config/app_config.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/shared/network/api_client.dart';
import 'package:marketplace_ops/shared/network/api_client_provider.dart';
import 'package:marketplace_ops/features/auth/infrastructure/auth_api.dart';
import 'package:marketplace_ops/features/auth/infrastructure/auth_repository.dart';
import 'package:marketplace_ops/features/auth/infrastructure/models/registration_result.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

class AuthState {
  final bool isLoading;
  final String? token;
  final String? userName;
  final String? userEmail;
  final AppRole role;
  final String? error;

  const AuthState({
    this.isLoading = false,
    this.token,
    this.userName,
    this.userEmail,
    this.role = AppRole.owner,
    this.error,
  });

  // 🔹 Splash screen'in kullandığı getter
  bool get isLoggedIn => token != null;
  bool hasPermission(AppPermission permission) =>
      role.hasPermission(permission);

  AuthState copyWith({
    bool? isLoading,
    String? token,
    String? userName,
    String? userEmail,
    AppRole? role,
    String? error,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      token: token ?? this.token,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      role: role ?? this.role,
      error: error,
    );
  }
}

// Provider’lar
final _authRepositoryProvider = Provider<AuthRepository>((ref) {
  final apiClient = ref.read(apiClientProvider);
  final api = AuthApi(apiClient);
  const storage = FlutterSecureStorage();
  return AuthRepository(api, storage);
});

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) {
    final repo = ref.read(_authRepositoryProvider);
    final apiClient = ref.read(apiClientProvider);
    return AuthController(repo, apiClient)..loadFromStorage();
  },
);

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._repo, this._apiClient) : super(const AuthState()) {
    _bindSupabaseAuthChanges();
  }

  final AuthRepository _repo;
  final ApiClient _apiClient;
  StreamSubscription<supabase.AuthState>? _authSubscription;

  Future<void> loadFromStorage() async {
    try {
      final stored = await _repo.loadFromStorage();
      if (stored.token != null && stored.token!.isNotEmpty) {
        _apiClient.updateToken(stored.token!);
        state = state.copyWith(
          token: stored.token,
          userName: stored.name,
          userEmail: stored.email,
          role: stored.role,
        );
      }
    } catch (_) {
      // Bozuk veri vs. olursa sessizce geç
    }
  }

  void _bindSupabaseAuthChanges() {
    if (!AppConfig.shouldUseSupabaseAuth) return;

    try {
      _authSubscription = supabase
          .Supabase
          .instance
          .client
          .auth
          .onAuthStateChange
          .listen(
            (event) {
              switch (event.event) {
                case supabase.AuthChangeEvent.signedOut:
                  _apiClient.updateToken(null);
                  state = const AuthState();
                  break;
                case supabase.AuthChangeEvent.signedIn:
                case supabase.AuthChangeEvent.initialSession:
                case supabase.AuthChangeEvent.tokenRefreshed:
                case supabase.AuthChangeEvent.userUpdated:
                case supabase.AuthChangeEvent.passwordRecovery:
                  unawaited(loadFromStorage());
                  break;
                default:
                  break;
              }
            },
            onError: (Object error, StackTrace stackTrace) {
              final message = error.toString().toLowerCase();
              if (message.contains('otp_expired') ||
                  message.contains('email link is invalid or has expired')) {
                return;
              }
            },
          );
    } catch (_) {
      _authSubscription = null;
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      final result = await _repo.login(email: email, password: password);

      _apiClient.updateToken(result.token);

      state = state.copyWith(
        isLoading: false,
        token: result.token,
        userName: result.name,
        userEmail: result.email,
        role: result.role,
      );
      return true;
    } catch (e) {
      // Güvenlik: login başarısızsa önceki oturumu taşımayalım.
      state = AuthState(
        isLoading: false,
        role: AppRole.owner,
        error: e.toString(),
      );
      return false;
    }
  }

  Future<RegistrationResult?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      final result = await _repo.register(
        name: name,
        email: email,
        password: password,
      );

      if (result.signedIn && result.token != null) {
        _apiClient.updateToken(result.token);
        state = state.copyWith(
          isLoading: false,
          token: result.token,
          userName: result.name,
          userEmail: result.email,
          role: result.role,
        );
      } else {
        _apiClient.updateToken(null);
        state = const AuthState();
      }

      return result;
    } catch (e) {
      state = AuthState(
        isLoading: false,
        role: AppRole.owner,
        error: e.toString(),
      );
      return null;
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    _apiClient.updateToken(null);
    state = const AuthState();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
