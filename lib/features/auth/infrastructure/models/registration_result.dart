import 'package:marketplace_ops/features/auth/domain/app_role.dart';

class RegistrationResult {
  const RegistrationResult({
    required this.email,
    required this.name,
    required this.role,
    required this.requiresEmailVerification,
    this.token,
  });

  final String? token;
  final String email;
  final String name;
  final AppRole role;
  final bool requiresEmailVerification;

  bool get signedIn => token != null && token!.isNotEmpty;
}
