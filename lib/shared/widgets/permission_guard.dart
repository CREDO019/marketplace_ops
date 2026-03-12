import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';

class PermissionGate extends ConsumerWidget {
  const PermissionGate({
    super.key,
    required this.permission,
    required this.child,
    this.title,
    this.description,
  });

  final AppPermission permission;
  final Widget child;
  final String? title;
  final String? description;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    if (authState.role.hasPermission(permission)) {
      return child;
    }

    return AccessDeniedState(
      title: title ?? AppStrings.t('Erişim kısıtlandı'),
      description: description ?? permission.deniedDescription,
    );
  }
}

class AccessDeniedState extends StatelessWidget {
  const AccessDeniedState({
    super.key,
    required this.title,
    required this.description,
  });

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: AppColors.statusCancelled.withValues(alpha: 0.16),
                ),
                boxShadow: AppShadows.card(AppColors.statusCancelled),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7F1D1D), Color(0xFFDC2626)],
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(
                      Icons.lock_person_rounded,
                      color: Colors.white,
                      size: 38,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.heading2,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySecondary.copyWith(height: 1.55),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void showPermissionDeniedSnackBar(
  BuildContext context, {
  required AppPermission permission,
  String? message,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message ?? permission.deniedDescription),
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.statusCancelled,
    ),
  );
}
