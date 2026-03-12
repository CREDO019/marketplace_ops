import 'package:marketplace_ops/features/auth/domain/app_role.dart';

enum TeamMemberStatus { active, pending }

class TeamMember {
  const TeamMember({
    required this.entityId,
    required this.email,
    required this.fullName,
    required this.role,
    required this.status,
    required this.isCurrentUser,
    required this.createdAt,
    this.memberId,
  });

  final String entityId;
  final String? memberId;
  final String email;
  final String fullName;
  final AppRole role;
  final TeamMemberStatus status;
  final bool isCurrentUser;
  final DateTime createdAt;

  bool get isPending => status == TeamMemberStatus.pending;

  String get initials {
    final source = fullName.trim().isNotEmpty ? fullName.trim() : email.trim();
    if (source.isEmpty) return '?';
    final parts = source.split(RegExp(r'\s+')).where((part) => part.isNotEmpty);
    final letters = parts.take(2).map((part) => part.substring(0, 1));
    final joined = letters.join();
    return joined.isEmpty
        ? source.substring(0, 1).toUpperCase()
        : joined.toUpperCase();
  }

  factory TeamMember.fromJson(Map<String, dynamic> json) {
    final statusRaw = (json['member_status'] ?? json['status'] ?? 'active')
        .toString()
        .trim()
        .toLowerCase();

    return TeamMember(
      entityId: (json['entity_id'] ?? json['id'] ?? '').toString(),
      memberId: json['member_id']?.toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      role: AppRoleX.fromString(json['role']?.toString()),
      status: statusRaw == 'pending'
          ? TeamMemberStatus.pending
          : TeamMemberStatus.active,
      isCurrentUser: json['is_current_user'] == true,
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
