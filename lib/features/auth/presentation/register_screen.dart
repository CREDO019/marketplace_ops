import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:marketplace_ops/core/config/app_config.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/shared/widgets/brand_logo.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  bool _isObscure = true;
  bool _isConfirmObscure = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    final controller = ref.read(authControllerProvider.notifier);
    final result = await controller.register(
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
    );

    if (!mounted || result == null) return;

    if (result.signedIn) {
      context.go('/app');
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          title: Text(AppStrings.t('Hesap oluşturuldu')),
          content: Text(
            AppStrings.t(
              'E-posta doğrulaması gerekiyor. ${result.email} adresindeki bağlantıyı onayla, ardından giriş yap. Bu e-posta için bekleyen davet varsa ekip ve rol ataması ilk oturumda otomatik uygulanır.',
            ),
            style: AppTextStyles.body.copyWith(height: 1.5),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(AppStrings.t('Tamam')),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    context.go('/login');
  }

  String? _normalizedError(String? error) {
    if (error == null || error.trim().isEmpty) return null;
    return error.replaceFirst('Exception: ', '').trim();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isSupabase = AppConfig.shouldUseSupabaseAuth;
    final errorText = _normalizedError(authState.error);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 520;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                24,
                compact ? 32 : 40,
                24,
                28 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: _RegisterPanel(
                    formKey: _formKey,
                    nameCtrl: _nameCtrl,
                    emailCtrl: _emailCtrl,
                    passwordCtrl: _passwordCtrl,
                    confirmPasswordCtrl: _confirmPasswordCtrl,
                    isObscure: _isObscure,
                    isConfirmObscure: _isConfirmObscure,
                    isLoading: authState.isLoading,
                    isSupabase: isSupabase,
                    errorText: errorText,
                    compact: compact,
                    onToggleObscure: () {
                      setState(() => _isObscure = !_isObscure);
                    },
                    onToggleConfirmObscure: () {
                      setState(() => _isConfirmObscure = !_isConfirmObscure);
                    },
                    onSubmit: _onSubmit,
                    onGoLogin: () => context.go('/login'),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RegisterPanel extends StatelessWidget {
  const _RegisterPanel({
    required this.formKey,
    required this.nameCtrl,
    required this.emailCtrl,
    required this.passwordCtrl,
    required this.confirmPasswordCtrl,
    required this.isObscure,
    required this.isConfirmObscure,
    required this.isLoading,
    required this.isSupabase,
    required this.errorText,
    required this.compact,
    required this.onToggleObscure,
    required this.onToggleConfirmObscure,
    required this.onSubmit,
    required this.onGoLogin,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final TextEditingController confirmPasswordCtrl;
  final bool isObscure;
  final bool isConfirmObscure;
  final bool isLoading;
  final bool isSupabase;
  final String? errorText;
  final bool compact;
  final VoidCallback onToggleObscure;
  final VoidCallback onToggleConfirmObscure;
  final VoidCallback onSubmit;
  final VoidCallback onGoLogin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 22 : 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.06),
            blurRadius: 30,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  MarketplaceOpsLogo(
                    markSize: compact ? 54 : 62,
                    showWordmark: false,
                  ),
                  SizedBox(height: compact ? 16 : 18),
                  Text(
                    AppStrings.t('Hesap oluştur'),
                    style: AppTextStyles.heading2.copyWith(
                      fontSize: compact ? 26 : 30,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppStrings.t(
                      'Davetliysen aynı e-postayla katıl. Kurucu hesap yalnızca ilk kurulumda açılır; sonrasında kayıt davet ile ilerler.',
                    ),
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            if (errorText != null) ...[
              _InlineErrorCard(message: errorText!),
              const SizedBox(height: 18),
            ],
            _RegisterInfoCard(isSupabase: isSupabase),
            const SizedBox(height: 18),
            _AuthInput(
              label: 'Ad soyad',
              hintText: AppStrings.t('Adınız Soyadınız'),
              controller: nameCtrl,
              prefixIcon: Icons.badge_rounded,
              validator: (value) {
                final name = (value ?? '').trim();
                if (name.length < 2) {
                  return AppStrings.t('Ad soyad gerekli');
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _AuthInput(
              label: 'E-posta',
              hintText: AppStrings.t('ornek@firma.com'),
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              prefixIcon: Icons.alternate_email_rounded,
              validator: (value) {
                final email = (value ?? '').trim();
                if (email.isEmpty) {
                  return AppStrings.t('E-posta gerekli');
                }
                if (!email.contains('@')) {
                  return AppStrings.t('Geçerli bir e-posta gir');
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _AuthInput(
              label: 'Şifre',
              hintText: AppStrings.t('En az 8 karakter'),
              controller: passwordCtrl,
              obscureText: isObscure,
              prefixIcon: Icons.lock_outline_rounded,
              suffix: IconButton(
                onPressed: onToggleObscure,
                icon: Icon(
                  isObscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.textSecondary,
                ),
              ),
              validator: (value) {
                final password = value ?? '';
                if (password.isEmpty) {
                  return AppStrings.t('Şifre gerekli');
                }
                if (password.length < 8) {
                  return AppStrings.t('Şifre en az 8 karakter olmalı');
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _AuthInput(
              label: 'Şifre tekrarı',
              hintText: AppStrings.t('Şifreyi tekrar girin'),
              controller: confirmPasswordCtrl,
              obscureText: isConfirmObscure,
              prefixIcon: Icons.verified_user_outlined,
              suffix: IconButton(
                onPressed: onToggleConfirmObscure,
                icon: Icon(
                  isConfirmObscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.textSecondary,
                ),
              ),
              validator: (value) {
                if ((value ?? '').isEmpty) {
                  return AppStrings.t('Şifre tekrar gerekli');
                }
                if (value != passwordCtrl.text) {
                  return AppStrings.t('Şifreler eşleşmiyor');
                }
                return null;
              },
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: compact ? 54 : 56,
              child: ElevatedButton(
                onPressed: isLoading ? null : onSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF111827),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFF9CA3AF),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : Text(
                        AppStrings.t('Hesap oluştur'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 14),
            Center(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  Text(
                    AppStrings.t('Zaten hesabın var mı?'),
                    style: AppTextStyles.bodySecondary,
                  ),
                  TextButton(
                    onPressed: isLoading ? null : onGoLogin,
                    child: Text(AppStrings.t('Giriş yap')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RegisterInfoCard extends StatelessWidget {
  const _RegisterInfoCard({required this.isSupabase});

  final bool isSupabase;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isSupabase
                      ? Icons.verified_user_rounded
                      : Icons.rocket_rounded,
                  color: const Color(0xFF111827),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppStrings.t('Güvenli kayıt modeli'),
                  style: AppTextStyles.subtitle.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            AppStrings.t(
              'Davetli kullanıcı aynı e-posta ile kayıt olursa ekip ve rol ataması ilk oturumda otomatik alınır. Açık kayıt sadece ilk kurucu hesap için mümkündür; aktif bir şirket varsa yeni hesaplar davet ile açılır.',
            ),
            style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _InlineErrorCard extends StatelessWidget {
  const _InlineErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              color: Color(0xFFDC2626),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppStrings.t(message),
              style: AppTextStyles.body.copyWith(
                color: const Color(0xFF991B1B),
                fontWeight: FontWeight.w600,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthInput extends StatelessWidget {
  const _AuthInput({
    required this.label,
    required this.hintText,
    required this.controller,
    required this.prefixIcon,
    required this.validator,
    this.keyboardType,
    this.obscureText = false,
    this.suffix,
  });

  final String label;
  final String hintText;
  final TextEditingController controller;
  final IconData prefixIcon;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffix;
  final String? Function(String?) validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.t(label),
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          validator: validator,
          style: AppTextStyles.body.copyWith(fontSize: 15.5),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: AppTextStyles.body.copyWith(
              color: AppColors.textSecondary.withValues(alpha: 0.78),
            ),
            prefixIcon: Icon(prefixIcon, color: AppColors.textSecondary),
            suffixIcon: suffix,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 18,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(
                color: Color(0xFF111827),
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(
                color: Color(0xFFEF4444),
                width: 1.2,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(
                color: Color(0xFFDC2626),
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
