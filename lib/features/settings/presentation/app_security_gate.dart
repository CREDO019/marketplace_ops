import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/core/routing/app_router.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/settings/application/app_lock_controller.dart';

class AppSecurityGate extends ConsumerStatefulWidget {
  const AppSecurityGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppSecurityGate> createState() => _AppSecurityGateState();
}

class _AppSecurityGateState extends ConsumerState<AppSecurityGate>
    with WidgetsBindingObserver {
  bool _hasPromptedCurrentLock = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = ref.read(appLockControllerProvider.notifier);

    switch (state) {
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        controller.onAppBackgrounded();
        break;
      case AppLifecycleState.resumed:
        controller.onAppResumed();
        break;
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final lockState = ref.watch(appLockControllerProvider);
    final shouldLock = authState.isLoggedIn && lockState.isLocked;

    if (!shouldLock) {
      _hasPromptedCurrentLock = false;
    } else if (!_hasPromptedCurrentLock && !lockState.isAuthenticating) {
      _hasPromptedCurrentLock = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(appLockControllerProvider.notifier).unlock();
      });
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (shouldLock)
          Positioned.fill(
            child: _LockOverlay(
              isAuthenticating: lockState.isAuthenticating,
              description: lockState.reasonLabel,
              errorMessage: lockState.errorMessage,
              onUnlock: () async {
                final success = await ref
                    .read(appLockControllerProvider.notifier)
                    .unlock();
                if (!success) {
                  _hasPromptedCurrentLock = true;
                }
              },
              onLogout: () async {
                await ref.read(authControllerProvider.notifier).logout();
                AppRouter.router.go('/login');
              },
            ),
          ),
      ],
    );
  }
}

class _LockOverlay extends StatelessWidget {
  const _LockOverlay({
    required this.isAuthenticating,
    required this.description,
    required this.errorMessage,
    required this.onUnlock,
    required this.onLogout,
  });

  final bool isAuthenticating;
  final String description;
  final String? errorMessage;
  final Future<void> Function() onUnlock;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFF5F7FA),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppShadows.card(const Color(0xFF111827)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF111827), Color(0xFF0F766E)],
                        ),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Icon(
                        Icons.fingerprint_rounded,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      AppStrings.t('Erişim koruması aktif'),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.heading2,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      AppStrings.t(description),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodySecondary.copyWith(height: 1.5),
                    ),
                    if (errorMessage != null && errorMessage!.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.statusCancelled.withValues(
                              alpha: 0.08,
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: AppColors.statusCancelled.withValues(
                                alpha: 0.12,
                              ),
                            ),
                          ),
                          child: Text(
                            AppStrings.t(errorMessage!),
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.statusCancelled,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: isAuthenticating ? null : onUnlock,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF111827),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        icon: isAuthenticating
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.verified_user_rounded),
                        label: Text(
                          AppStrings.t(
                            isAuthenticating
                                ? 'Doğrulanıyor...'
                                : 'Biyometri ile aç',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: isAuthenticating ? null : onLogout,
                      icon: const Icon(Icons.logout_rounded),
                      label: Text(AppStrings.t('Oturumu kapat')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
