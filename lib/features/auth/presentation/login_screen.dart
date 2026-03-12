import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:marketplace_ops/core/config/app_config.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/shared/widgets/brand_logo.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController(
    text: AppConfig.useMockAuth && !AppConfig.shouldUseSupabaseAuth
        ? 'demo@marketplace.local'
        : '',
  );
  final _passwordCtrl = TextEditingController(
    text: AppConfig.useMockAuth && !AppConfig.shouldUseSupabaseAuth
        ? '123456'
        : '',
  );

  bool _isObscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    final auth = ref.read(authControllerProvider.notifier);
    final success = await auth.login(
      _emailCtrl.text.trim(),
      _passwordCtrl.text,
    );

    if (!mounted) {
      return;
    }

    if (success) {
      context.go('/app');
    }
  }

  String? _normalizedError(String? error) {
    if (error == null || error.trim().isEmpty) {
      return null;
    }
    return error.replaceFirst('Exception: ', '').trim();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isSupabase = AppConfig.shouldUseSupabaseAuth;
    final isMockMode = AppConfig.useMockAuth && !isSupabase;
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
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, child) {
                    return Opacity(
                      opacity: value,
                      child: Transform.translate(
                        offset: Offset(0, 18 * (1 - value)),
                        child: child,
                      ),
                    );
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: _LoginPanel(
                      formKey: _formKey,
                      emailCtrl: _emailCtrl,
                      passwordCtrl: _passwordCtrl,
                      isObscure: _isObscure,
                      isLoading: authState.isLoading,
                      isSupabase: isSupabase,
                      isMockMode: isMockMode,
                      errorText: errorText,
                      compact: compact,
                      onToggleObscure: () {
                        setState(() => _isObscure = !_isObscure);
                      },
                      onSubmit: _onSubmit,
                      onGoRegister: () => context.go('/register'),
                    ),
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

class _LoginPanel extends StatelessWidget {
  const _LoginPanel({
    required this.formKey,
    required this.emailCtrl,
    required this.passwordCtrl,
    required this.isObscure,
    required this.isLoading,
    required this.isSupabase,
    required this.isMockMode,
    required this.errorText,
    this.compact = false,
    required this.onToggleObscure,
    required this.onSubmit,
    required this.onGoRegister,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final bool isObscure;
  final bool isLoading;
  final bool isSupabase;
  final bool isMockMode;
  final String? errorText;
  final bool compact;
  final VoidCallback onToggleObscure;
  final VoidCallback onSubmit;
  final VoidCallback onGoRegister;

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
                    AppStrings.t('Giriş yap'),
                    style: AppTextStyles.heading2.copyWith(
                      fontSize: compact ? 26 : 30,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppStrings.t('Hesabınla oturum aç ve paneline devam et.'),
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
            _LoginInput(
              label: 'E-posta',
              hintText: AppStrings.t('ornek@firma.com'),
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              prefixIcon: Icons.alternate_email_rounded,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return AppStrings.t('E-posta gerekli');
                }
                if (!value.contains('@')) {
                  return AppStrings.t('Geçerli bir e-posta gir');
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _LoginInput(
              label: 'Şifre',
              hintText: AppStrings.t('Şifrenizi girin'),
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
                if (value == null || value.isEmpty) {
                  return AppStrings.t('Şifre gerekli');
                }
                if (value.length < 4) {
                  return AppStrings.t('Şifre çok kısa');
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _EnvironmentCard(
              isSupabase: isSupabase,
              isMockMode: isMockMode,
              compact: compact,
            ),
            if (isMockMode) ...[
              const SizedBox(height: 14),
              _DemoAccessCard(compact: compact),
            ],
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
                        AppStrings.t('Giriş yap'),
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
                    AppStrings.t('Hesabın yok mu?'),
                    style: AppTextStyles.bodySecondary,
                  ),
                  TextButton(
                    onPressed: isLoading ? null : onGoRegister,
                    child: Text(AppStrings.t('Hesap oluştur')),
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

class _EnvironmentCard extends StatelessWidget {
  const _EnvironmentCard({
    required this.isSupabase,
    required this.isMockMode,
    this.compact = false,
  });

  final bool isSupabase;
  final bool isMockMode;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 14 : 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(compact ? 18 : 22),
        color: const Color(0xFFF9FAFB),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Container(
            width: compact ? 40 : 46,
            height: compact ? 40 : 46,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(compact ? 14 : 16),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Icon(
              isSupabase
                  ? Icons.cloud_done_rounded
                  : isMockMode
                  ? Icons.rocket_launch_rounded
                  : Icons.developer_mode_rounded,
              color: const Color(0xFF111827),
              size: compact ? 20 : 24,
            ),
          ),
          SizedBox(width: compact ? 12 : 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.t(
                    isSupabase
                        ? 'Canlı kimlik doğrulama'
                        : isMockMode
                        ? 'Demo erişim modu'
                        : 'Geliştirme erişimi',
                  ),
                  style: AppTextStyles.subtitle.copyWith(
                    fontSize: compact ? 14 : 15,
                  ),
                ),
                SizedBox(height: compact ? 2 : 4),
                Text(
                  AppStrings.t(
                    isSupabase
                        ? 'Gerçek kullanıcı oturumu ile giriş yapılır.'
                        : isMockMode
                        ? 'Test akışı için ön tanımlı kimlik bilgileri hazır.'
                        : 'Bu ortamda canlı kimlik sağlayıcısı kapalı.',
                  ),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: compact ? 11.8 : null,
                    height: compact ? 1.35 : 1.45,
                  ),
                ),
              ],
            ),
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

class _LoginInput extends StatelessWidget {
  const _LoginInput({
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

class _DemoAccessCard extends StatelessWidget {
  const _DemoAccessCard({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 14 : 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(compact ? 18 : 20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: compact ? 32 : 36,
                height: compact ? 32 : 36,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(compact ? 10 : 12),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: const Icon(
                  Icons.vpn_key_rounded,
                  color: Color(0xFF111827),
                ),
              ),
              SizedBox(width: compact ? 10 : 12),
              Text(
                AppStrings.t('Hazır demo hesabı'),
                style: AppTextStyles.subtitle.copyWith(
                  fontSize: compact ? 14 : 15,
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 12 : 14),
          if (compact)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: const [
                _DemoChip(label: 'E-posta', value: 'demo@marketplace.local'),
                _DemoChip(label: 'Şifre', value: '123456'),
              ],
            )
          else ...[
            const _DemoRow(label: 'E-posta', value: 'demo@marketplace.local'),
            const SizedBox(height: 8),
            const _DemoRow(label: 'Şifre', value: '123456'),
          ],
        ],
      ),
    );
  }
}

class _DemoChip extends StatelessWidget {
  const _DemoChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.t(label),
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTextStyles.body.copyWith(
              fontSize: 13.4,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoRow extends StatelessWidget {
  const _DemoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 62,
          child: Text(
            AppStrings.t(label),
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.86),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              value,
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}
