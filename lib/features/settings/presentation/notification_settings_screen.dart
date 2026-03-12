import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/settings/application/settings_controller.dart';
import 'package:marketplace_ops/features/settings/infrastructure/models/notification_settings.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  bool _initialized = false;

  bool _pushNotifications = true;
  bool _emailNotifications = true;
  bool _newOrders = true;
  bool _orderStatusChange = true;
  bool _orderCancellation = true;
  bool _lowStock = true;
  bool _outOfStock = true;
  bool _stockUpdates = false;
  bool _newPayments = true;
  bool _invoiceReminders = true;
  bool _dailyReports = false;
  bool _systemUpdates = true;
  bool _securityAlerts = true;
  bool _marketingEmails = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(settingsControllerProvider.notifier).loadNotificationSettings();
    });
  }

  void _sync(SettingsState state) {
    if (_initialized || state.notificationSettings == null) return;
    final s = state.notificationSettings!;
    _initialized = true;
    _pushNotifications = s.pushNotifications;
    _emailNotifications = s.emailNotifications;
    _newOrders = s.newOrders;
    _orderStatusChange = s.orderStatusChange;
    _orderCancellation = s.orderCancellation;
    _lowStock = s.lowStock;
    _outOfStock = s.outOfStock;
    _stockUpdates = s.stockUpdates;
    _newPayments = s.newPayments;
    _invoiceReminders = s.invoiceReminders;
    _dailyReports = s.dailyReports;
    _systemUpdates = s.systemUpdates;
    _securityAlerts = s.securityAlerts;
    _marketingEmails = s.marketingEmails;
  }

  NotificationSettings _toSettings() {
    return NotificationSettings(
      pushNotifications: _pushNotifications,
      emailNotifications: _emailNotifications,
      newOrders: _newOrders,
      orderStatusChange: _orderStatusChange,
      orderCancellation: _orderCancellation,
      lowStock: _lowStock,
      outOfStock: _outOfStock,
      stockUpdates: _stockUpdates,
      newPayments: _newPayments,
      invoiceReminders: _invoiceReminders,
      dailyReports: _dailyReports,
      systemUpdates: _systemUpdates,
      securityAlerts: _securityAlerts,
      marketingEmails: _marketingEmails,
    );
  }

  Future<void> _save() async {
    final ok = await ref
        .read(settingsControllerProvider.notifier)
        .saveNotificationSettings(_toSettings());

    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.t('Bildirim tercihleri kaydedildi')),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.secondary,
        ),
      );
      Navigator.of(context).pop(true);
      return;
    }

    final state = ref.read(settingsControllerProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          state.errorMessage ?? 'Bildirim tercihleri kaydedilemedi',
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.statusCancelled,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(settingsControllerProvider);
    _sync(state);

    final enabledCount = [
      _pushNotifications,
      _emailNotifications,
      _newOrders,
      _orderStatusChange,
      _orderCancellation,
      _lowStock,
      _outOfStock,
      _stockUpdates,
      _newPayments,
      _invoiceReminders,
      _dailyReports,
      _systemUpdates,
      _securityAlerts,
      _marketingEmails,
    ].where((value) => value).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      bottomNavigationBar: _BottomBar(
        isSaving: state.isNotificationSaving,
        onTap: _save,
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF5F7FA), Color(0xFFFFFFFF)],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              top: -120,
              right: -70,
              child: _BackgroundOrb(
                size: 250,
                colors: [Color(0x3310B981), Color(0x0010B981)],
              ),
            ),
            const Positioned(
              top: 250,
              left: -90,
              child: _BackgroundOrb(
                size: 220,
                colors: [Color(0x222563EB), Color(0x002563EB)],
              ),
            ),
            SafeArea(
              child:
                  state.isNotificationsLoading &&
                      state.notificationSettings == null
                  ? Center(child: CircularProgressIndicator())
                  : CustomScrollView(
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 130),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate.fixed([
                              _TopBar(
                                onBack: () => Navigator.of(context).maybePop(),
                              ),
                              const SizedBox(height: 20),
                              _HeroCard(enabledCount: enabledCount),
                              const SizedBox(height: 24),
                              const _SectionHeader(
                                eyebrow: 'BİLDİRİM AĞI',
                                title: 'İletişim akışı',
                                subtitle:
                                    'Sipariş, stok, finans ve sistem uyarıları ayrı bloklarda yönetilir.',
                              ),
                              const SizedBox(height: 14),
                              _SectionCard(
                                title: 'Ana kanallar',
                                icon: Icons.notifications_active_rounded,
                                color: AppColors.secondary,
                                child: Column(
                                  children: [
                                    _SwitchTile(
                                      label: 'Push bildirimleri',
                                      subtitle:
                                          'Mobil uygulama uyarılarını aç.',
                                      value: _pushNotifications,
                                      onChanged: (value) => setState(
                                        () => _pushNotifications = value,
                                      ),
                                    ),
                                    const Divider(height: 28),
                                    _SwitchTile(
                                      label: 'E-posta bildirimleri',
                                      subtitle:
                                          'Kritik olayları e-posta ile ilet.',
                                      value: _emailNotifications,
                                      onChanged: (value) => setState(
                                        () => _emailNotifications = value,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              _SectionCard(
                                title: 'Sipariş bildirimleri',
                                icon: Icons.shopping_bag_rounded,
                                color: AppColors.statusNew,
                                child: Column(
                                  children: [
                                    _SwitchTile(
                                      label: 'Yeni siparişler',
                                      subtitle:
                                          'Yeni sipariş geldiğinde anlık uyarı üret.',
                                      value: _newOrders,
                                      onChanged: (value) =>
                                          setState(() => _newOrders = value),
                                    ),
                                    const Divider(height: 28),
                                    _SwitchTile(
                                      label: 'Durum değişiklikleri',
                                      subtitle:
                                          'Sipariş akışındaki kritik geçişleri izle.',
                                      value: _orderStatusChange,
                                      onChanged: (value) => setState(
                                        () => _orderStatusChange = value,
                                      ),
                                    ),
                                    const Divider(height: 28),
                                    _SwitchTile(
                                      label: 'İptal bildirimleri',
                                      subtitle:
                                          'İptal durumlarında operasyonu haberdar et.',
                                      value: _orderCancellation,
                                      onChanged: (value) => setState(
                                        () => _orderCancellation = value,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              _SectionCard(
                                title: 'Stok ve finans',
                                icon: Icons.inventory_2_rounded,
                                color: AppColors.statusShipping,
                                child: Column(
                                  children: [
                                    _SwitchTile(
                                      label: 'Düşük stok',
                                      subtitle:
                                          'Kritik stok seviyelerini bildir.',
                                      value: _lowStock,
                                      onChanged: (value) =>
                                          setState(() => _lowStock = value),
                                    ),
                                    const Divider(height: 28),
                                    _SwitchTile(
                                      label: 'Stok tükendi',
                                      subtitle:
                                          'Stok sıfırlandığında müdahale oluştur.',
                                      value: _outOfStock,
                                      onChanged: (value) =>
                                          setState(() => _outOfStock = value),
                                    ),
                                    const Divider(height: 28),
                                    _SwitchTile(
                                      label: 'Stok güncellemeleri',
                                      subtitle:
                                          'Elle yapılan stok değişimlerini izle.',
                                      value: _stockUpdates,
                                      onChanged: (value) =>
                                          setState(() => _stockUpdates = value),
                                    ),
                                    const Divider(height: 28),
                                    _SwitchTile(
                                      label: 'Yeni ödemeler',
                                      subtitle:
                                          'Tahsilat akışını bildirimle takip et.',
                                      value: _newPayments,
                                      onChanged: (value) =>
                                          setState(() => _newPayments = value),
                                    ),
                                    const Divider(height: 28),
                                    _SwitchTile(
                                      label: 'Fatura hatırlatmaları',
                                      subtitle:
                                          'Belge ve ödeme tarihlerini anımsat.',
                                      value: _invoiceReminders,
                                      onChanged: (value) => setState(
                                        () => _invoiceReminders = value,
                                      ),
                                    ),
                                    const Divider(height: 28),
                                    _SwitchTile(
                                      label: 'Günlük rapor',
                                      subtitle: 'Gün sonu özetini üret.',
                                      value: _dailyReports,
                                      onChanged: (value) =>
                                          setState(() => _dailyReports = value),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              _SectionCard(
                                title: 'Sistem bildirimi',
                                icon: Icons.settings_rounded,
                                color: AppColors.primary,
                                child: Column(
                                  children: [
                                    _SwitchTile(
                                      label: 'Sistem güncellemeleri',
                                      subtitle:
                                          'Yeni sürüm ve bakım notlarını bildir.',
                                      value: _systemUpdates,
                                      onChanged: (value) => setState(
                                        () => _systemUpdates = value,
                                      ),
                                    ),
                                    const Divider(height: 28),
                                    _SwitchTile(
                                      label: 'Güvenlik uyarıları',
                                      subtitle:
                                          'Oturum ve erişim risklerini bildir.',
                                      value: _securityAlerts,
                                      onChanged: (value) => setState(
                                        () => _securityAlerts = value,
                                      ),
                                    ),
                                    const Divider(height: 28),
                                    _SwitchTile(
                                      label: 'Pazarlama e-postaları',
                                      subtitle:
                                          'Tanıtım ve kampanya iletilerini al.',
                                      value: _marketingEmails,
                                      onChanged: (value) => setState(
                                        () => _marketingEmails = value,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ]),
                          ),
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

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Material(
          color: Colors.white.withValues(alpha: 0.86),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onBack,
            borderRadius: BorderRadius.circular(18),
            child: const SizedBox(
              width: 52,
              height: 52,
              child: Icon(Icons.arrow_back_rounded),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.t('Bildirim tercihleri'),
                style: AppTextStyles.heading1.copyWith(fontSize: 30),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.t('İletişim ve operasyon uyarılarını yönet.'),
                style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.enabledCount});

  final int enabledCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF10B981), Color(0xFF0F172A)],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: AppShadows.gradient(AppColors.secondary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Pill(
            label: '$enabledCount tercih açık',
            icon: Icons.notifications_rounded,
          ),
          const SizedBox(height: 16),
          Text(
            AppStrings.t('Bildirim merkezi'),
            style: AppTextStyles.heading1.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(
              'Sipariş, stok, finans ve sistem olayları için hangi kanalların aktif olacağını belirle.',
            ),
            style: AppTextStyles.body.copyWith(
              color: Colors.white.withValues(alpha: 0.88),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            AppStrings.t(label),
            style: AppTextStyles.caption.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.t(eyebrow),
          style: AppTextStyles.caption.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.8,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          AppStrings.t(title),
          style: AppTextStyles.heading1.copyWith(fontSize: 26),
        ),
        const SizedBox(height: 6),
        Text(
          AppStrings.t(subtitle),
          style: AppTextStyles.bodySecondary.copyWith(height: 1.55),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: color.withValues(alpha: 0.12)),
        boxShadow: AppShadows.card(color),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppStrings.t(title),
                  style: AppTextStyles.heading3.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.t(label),
                style: AppTextStyles.subtitle.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AppStrings.t(subtitle),
                style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: AppColors.secondary,
          activeTrackColor: AppColors.secondary.withValues(alpha: 0.35),
        ),
      ],
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.isSaving, required this.onTap});

  final bool isSaving;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF10B981), Color(0xFF059669)],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppShadows.gradient(AppColors.secondary),
          ),
          child: SizedBox(
            height: 58,
            child: ElevatedButton.icon(
              onPressed: isSaving ? null : onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
              icon: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_rounded),
              label: Text(isSaving ? 'Kaydediliyor...' : 'Bildirimleri kaydet'),
            ),
          ),
        ),
      ),
    );
  }
}

class _BackgroundOrb extends StatelessWidget {
  const _BackgroundOrb({required this.size, required this.colors});

  final double size;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: colors),
        ),
        child: SizedBox(width: size, height: size),
      ),
    );
  }
}
