import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/application/auth_controller.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/settings/application/team_members_controller.dart';
import 'package:marketplace_ops/features/settings/infrastructure/models/team_member.dart';
import 'package:marketplace_ops/shared/widgets/permission_guard.dart';

class TeamMembersScreen extends ConsumerStatefulWidget {
  const TeamMembersScreen({super.key});

  @override
  ConsumerState<TeamMembersScreen> createState() => _TeamMembersScreenState();
}

class _TeamMembersScreenState extends ConsumerState<TeamMembersScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  DateFormat get _dateFormat =>
      DateFormat('dd MMM yyyy', AppStrings.dateLocale);

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(teamMembersControllerProvider.notifier).load(force: true),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() {
    return ref.read(teamMembersControllerProvider.notifier).load(force: true);
  }

  List<TeamMember> _filteredMembers(List<TeamMember> items) {
    final needle = _searchQuery.trim().toLowerCase();
    if (needle.isEmpty) return items;
    return items
        .where((item) {
          return item.fullName.toLowerCase().contains(needle) ||
              item.email.toLowerCase().contains(needle) ||
              item.role.displayName.toLowerCase().contains(needle);
        })
        .toList(growable: false);
  }

  bool _canEditMember(AppRole actorRole, TeamMember member) {
    if (member.isCurrentUser) return false;
    if (actorRole == AppRole.owner) {
      return member.role != AppRole.owner;
    }
    if (actorRole == AppRole.admin) {
      return member.role != AppRole.owner && member.role != AppRole.admin;
    }
    return false;
  }

  bool _canRevokeInvite(AppRole actorRole, TeamMember member) {
    if (!member.isPending) return false;
    if (actorRole == AppRole.owner) return true;
    if (actorRole == AppRole.admin) return member.role != AppRole.admin;
    return false;
  }

  List<AppRole> _inviteRoles(AppRole actorRole) {
    if (actorRole == AppRole.owner) {
      return const [
        AppRole.admin,
        AppRole.manager,
        AppRole.operator,
        AppRole.viewer,
      ];
    }
    if (actorRole == AppRole.admin) {
      return const [AppRole.manager, AppRole.operator, AppRole.viewer];
    }
    return const [];
  }

  Future<void> _openInviteSheet(AppRole actorRole) async {
    final roles = _inviteRoles(actorRole);
    if (roles.isEmpty) return;

    final payload = await showModalBottomSheet<_InvitePayload>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => _InviteMemberSheet(availableRoles: roles),
    );

    if (!mounted || payload == null) return;

    final ok = await ref
        .read(teamMembersControllerProvider.notifier)
        .inviteMember(email: payload.email, role: payload.role);

    if (!mounted) return;
    final state = ref.read(teamMembersControllerProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? AppStrings.t(
                  'Davet kaydı oluşturuldu. Kullanıcı bu e-posta ile giriş yaptığında rol otomatik uygulanacak.',
                )
              : (state.errorMessage ??
                    AppStrings.t('Üye daveti oluşturulamadı')),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: ok ? AppColors.secondary : AppColors.statusCancelled,
      ),
    );
  }

  Future<void> _changeRole(AppRole actorRole, TeamMember member) async {
    final roles = _inviteRoles(actorRole);
    if (roles.isEmpty || member.memberId == null) return;

    final nextRole = await showModalBottomSheet<AppRole>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => _RolePickerSheet(
        currentRole: member.role,
        availableRoles: roles,
        memberName: member.fullName,
      ),
    );

    if (!mounted || nextRole == null || nextRole == member.role) return;

    final ok = await ref
        .read(teamMembersControllerProvider.notifier)
        .updateRole(memberId: member.memberId!, role: nextRole);

    if (!mounted) return;
    final state = ref.read(teamMembersControllerProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? AppStrings.t('${member.fullName} için rol güncellendi.')
              : (state.errorMessage ?? AppStrings.t('Rol güncellenemedi')),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: ok ? AppColors.secondary : AppColors.statusCancelled,
      ),
    );
  }

  Future<void> _revokeInvite(TeamMember member) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          title: Text(AppStrings.t('Daveti iptal et')),
          content: Text(
            AppStrings.t(
              '${member.email} için bekleyen daveti silmek üzeresin. Bu işlem geri alınmaz.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(AppStrings.t('Vazgeç')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.statusCancelled,
              ),
              child: Text(AppStrings.t('Davet iptal')),
            ),
          ],
        );
      },
    );

    if (approved != true || !mounted) return;

    final ok = await ref
        .read(teamMembersControllerProvider.notifier)
        .revokeInvite(member.entityId);

    if (!mounted) return;
    final state = ref.read(teamMembersControllerProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? AppStrings.t('Bekleyen davet iptal edildi.')
              : (state.errorMessage ?? AppStrings.t('Davet iptal edilemedi')),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: ok ? AppColors.secondary : AppColors.statusCancelled,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    if (!authState.hasPermission(AppPermission.manageTeamMembers)) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F7FA),
        body: AccessDeniedState(
          title: AppStrings.t('Ekip yönetimi kapalı'),
          description: AppPermission.manageTeamMembers.deniedDescription,
        ),
      );
    }

    final state = ref.watch(teamMembersControllerProvider);
    final items = _filteredMembers(state.members);
    final activeCount = state.members.where((item) => !item.isPending).length;
    final pendingCount = state.members.where((item) => item.isPending).length;
    final managerCount = state.members
        .where((item) => item.role == AppRole.manager && !item.isPending)
        .length;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: state.isSaving
            ? null
            : () => _openInviteSheet(authState.role),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: Icon(
          state.isSaving ? Icons.hourglass_top_rounded : Icons.person_add_alt_1,
        ),
        label: Text(
          AppStrings.t('Üye davet et'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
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
                colors: [Color(0x332563EB), Color(0x002563EB)],
              ),
            ),
            const Positioned(
              top: 240,
              left: -90,
              child: _BackgroundOrb(
                size: 220,
                colors: [Color(0x2210B981), Color(0x0010B981)],
              ),
            ),
            RefreshIndicator(
              onRefresh: _refresh,
              color: AppColors.primary,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverSafeArea(
                    sliver: SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate.fixed([
                          Row(
                            children: [
                              _HeaderButton(
                                icon: Icons.arrow_back_ios_new_rounded,
                                onTap: () => Navigator.of(context).maybePop(),
                              ),
                              const Spacer(),
                              _HeaderButton(
                                icon: state.isLoading
                                    ? Icons.autorenew_rounded
                                    : Icons.refresh_rounded,
                                onTap: state.isLoading
                                    ? null
                                    : () {
                                        _refresh();
                                      },
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          _HeroCard(
                            activeCount: activeCount,
                            pendingCount: pendingCount,
                            managerCount: managerCount,
                            currentRole: authState.role.displayName,
                          ),
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(
                                color: const Color(0xFFBFDBFE),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Icon(
                                    Icons.shield_rounded,
                                    color: Color(0xFF2563EB),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        AppStrings.t('Rol atamasi canli'),
                                        style: AppTextStyles.subtitle.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        AppStrings.t(
                                          'Buradan olusturulan davetler, ayni e-posta ile giris yapan kullanicida otomatik claim edilir. Owner ve admin disindaki roller uygulama icinde kisitli hareket eder.',
                                        ),
                                        style: AppTextStyles.bodySecondary
                                            .copyWith(height: 1.45),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: AppShadows.card(AppColors.primary),
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: (value) =>
                                  setState(() => _searchQuery = value),
                              decoration: InputDecoration(
                                hintText: AppStrings.t(
                                  'Üye adı, e-posta veya rol',
                                ),
                                prefixIcon: const Icon(Icons.search_rounded),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.22,
                                    ),
                                  ),
                                ),
                                fillColor: Colors.white,
                                filled: true,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          if (state.errorMessage != null &&
                              state.members.isEmpty)
                            _ErrorState(
                              message: state.errorMessage!,
                              onRetry: _refresh,
                            )
                          else if (state.isLoading && state.members.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 80),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (items.isEmpty)
                            const _EmptyState()
                          else
                            ...items.map(
                              (member) => Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: _MemberCard(
                                  member: member,
                                  dateLabel: _dateFormat.format(
                                    member.createdAt,
                                  ),
                                  canEdit: _canEditMember(
                                    authState.role,
                                    member,
                                  ),
                                  canRevokeInvite: _canRevokeInvite(
                                    authState.role,
                                    member,
                                  ),
                                  onChangeRole: () =>
                                      _changeRole(authState.role, member),
                                  onRevokeInvite: () => _revokeInvite(member),
                                ),
                              ),
                            ),
                        ]),
                      ),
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

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.activeCount,
    required this.pendingCount,
    required this.managerCount,
    required this.currentRole,
  });

  final int activeCount;
  final int pendingCount;
  final int managerCount;
  final String currentRole;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF2563EB)],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: AppShadows.gradient(AppColors.primary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.t('Ekip ve Roller'),
            style: AppTextStyles.heading1.copyWith(
              color: Colors.white,
              fontSize: 28,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(
              'Ekibe kimlerin girdigini, hangi rolde oldugunu ve bekleyen davetleri tek ekrandan yonet.',
            ),
            style: AppTextStyles.body.copyWith(
              color: Colors.white.withValues(alpha: 0.86),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeroPill(
                icon: Icons.verified_user_rounded,
                label: AppStrings.t('Sen: $currentRole'),
              ),
              _HeroPill(
                icon: Icons.groups_rounded,
                label: AppStrings.t('$activeCount aktif uye'),
              ),
              _HeroPill(
                icon: Icons.schedule_send_rounded,
                label: AppStrings.t('$pendingCount bekleyen davet'),
              ),
              _HeroPill(
                icon: Icons.hub_rounded,
                label: AppStrings.t('$managerCount yonetici / mudur'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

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
            label,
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

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.86),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: 52,
          height: 52,
          child: Icon(
            icon,
            color: onTap == null ? AppColors.border : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.member,
    required this.dateLabel,
    required this.canEdit,
    required this.canRevokeInvite,
    required this.onChangeRole,
    required this.onRevokeInvite,
  });

  final TeamMember member;
  final String dateLabel;
  final bool canEdit;
  final bool canRevokeInvite;
  final VoidCallback onChangeRole;
  final VoidCallback onRevokeInvite;

  Color _roleColor(AppRole role) {
    switch (role) {
      case AppRole.owner:
        return const Color(0xFF7C3AED);
      case AppRole.admin:
        return const Color(0xFF2563EB);
      case AppRole.manager:
        return const Color(0xFF0F766E);
      case AppRole.operator:
        return const Color(0xFFEA580C);
      case AppRole.viewer:
        return const Color(0xFF475569);
    }
  }

  @override
  Widget build(BuildContext context) {
    final roleColor = _roleColor(member.role);
    final statusColor = member.isPending
        ? const Color(0xFFEA580C)
        : AppColors.secondary;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: member.isPending
              ? statusColor.withValues(alpha: 0.14)
              : roleColor.withValues(alpha: 0.12),
        ),
        boxShadow: AppShadows.card(roleColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: roleColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Center(
                  child: Text(
                    member.initials,
                    style: AppTextStyles.subtitle.copyWith(
                      color: roleColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.fullName.trim().isEmpty
                          ? member.email
                          : member.fullName,
                      style: AppTextStyles.heading3.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(member.email, style: AppTextStyles.bodySecondary),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _InfoChip(
                          icon: Icons.badge_rounded,
                          label: member.role.displayName,
                          color: roleColor,
                        ),
                        _InfoChip(
                          icon: member.isPending
                              ? Icons.schedule_send_rounded
                              : Icons.verified_rounded,
                          label: member.isPending
                              ? AppStrings.t('Bekleyen davet')
                              : (member.isCurrentUser
                                    ? AppStrings.t('Bu hesap')
                                    : AppStrings.t('Aktif uye')),
                          color: statusColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  member.isPending
                      ? AppStrings.t('Davet olusturuldu: $dateLabel')
                      : AppStrings.t('Ekibe katilim: $dateLabel'),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (canRevokeInvite)
                TextButton.icon(
                  onPressed: onRevokeInvite,
                  icon: const Icon(Icons.close_rounded),
                  label: Text(AppStrings.t('Daveti iptal')),
                ),
              if (canEdit)
                OutlinedButton.icon(
                  onPressed: onChangeRole,
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: Text(AppStrings.t('Rol değiştir')),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _InviteMemberSheet extends StatefulWidget {
  const _InviteMemberSheet({required this.availableRoles});

  final List<AppRole> availableRoles;

  @override
  State<_InviteMemberSheet> createState() => _InviteMemberSheetState();
}

class _InviteMemberSheetState extends State<_InviteMemberSheet> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  late AppRole _selectedRole;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.availableRoles.first;
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 8,
          bottom: 20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppStrings.t('Yeni uye davet et'),
                  style: AppTextStyles.heading2,
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.t(
                    'Sistem bir davet kaydi olusturur. Uye ayni e-posta ile oturum actiginda rol ve ekip bilgisi otomatik atanir.',
                  ),
                  style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: AppStrings.t('E-posta'),
                    prefixIcon: const Icon(Icons.alternate_email_rounded),
                  ),
                  validator: (value) {
                    final email = (value ?? '').trim();
                    if (email.isEmpty || !email.contains('@')) {
                      return AppStrings.t('Gecerli bir e-posta gir.');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                Text(
                  AppStrings.t('Rol secimi'),
                  style: AppTextStyles.subtitle.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                ...widget.availableRoles.map(
                  (role) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _SelectableRoleCard(
                      role: role,
                      selected: _selectedRole == role,
                      onTap: () => setState(() => _selectedRole = role),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      if (!_formKey.currentState!.validate()) return;
                      Navigator.of(context).pop(
                        _InvitePayload(
                          email: _emailController.text.trim(),
                          role: _selectedRole,
                        ),
                      );
                    },
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: Text(AppStrings.t('Daveti kaydet')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RolePickerSheet extends StatelessWidget {
  const _RolePickerSheet({
    required this.currentRole,
    required this.availableRoles,
    required this.memberName,
  });

  final AppRole currentRole;
  final List<AppRole> availableRoles;
  final String memberName;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppStrings.t('Rol degistir'), style: AppTextStyles.heading2),
            const SizedBox(height: 8),
            Text(
              AppStrings.t('$memberName icin yeni erisim seviyesini sec.'),
              style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
            ),
            const SizedBox(height: 18),
            ...availableRoles.map(
              (role) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SelectableRoleCard(
                  role: role,
                  selected: currentRole == role,
                  onTap: () => Navigator.of(context).pop(role),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectableRoleCard extends StatelessWidget {
  const _SelectableRoleCard({
    required this.role,
    required this.selected,
    required this.onTap,
  });

  final AppRole role;
  final bool selected;
  final VoidCallback onTap;

  String _description(AppRole role) {
    switch (role) {
      case AppRole.owner:
        return AppStrings.t('Tum sistem, guvenlik ve ekip ayarlari.');
      case AppRole.admin:
        return AppStrings.t('Ekip, urun, depo, kanal ve operasyon yonetimi.');
      case AppRole.manager:
        return AppStrings.t('Operasyon, stok, siparis ve kargo yonetimi.');
      case AppRole.operator:
        return AppStrings.t('Toplama, sayim ve operasyon islemleri.');
      case AppRole.viewer:
        return AppStrings.t('Sadece goruntuleme, degisiklik yapamaz.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      role.displayName,
                      style: AppTextStyles.subtitle.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _description(role),
                      style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? AppColors.primary : AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppShadows.card(AppColors.primary),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(Icons.groups_rounded, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(
            AppStrings.t('Henuz ekip kaydi yok'),
            style: AppTextStyles.heading3,
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.t(
              'Ilk daveti olusturarak operator, yonetici veya gozlemci rolleri atayabilirsin.',
            ),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppColors.statusCancelled.withValues(alpha: 0.14),
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.statusCancelled,
            size: 34,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySecondary.copyWith(height: 1.45),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              onRetry();
            },
            child: Text(AppStrings.t('Tekrar dene')),
          ),
        ],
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
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: colors),
        ),
      ),
    );
  }
}

class _InvitePayload {
  const _InvitePayload({required this.email, required this.role});

  final String email;
  final AppRole role;
}
