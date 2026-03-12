import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/settings/application/settings_controller.dart';
import 'package:marketplace_ops/features/settings/infrastructure/models/team_member.dart';
import 'package:marketplace_ops/features/settings/infrastructure/settings_repository.dart';

class TeamMembersState {
  const TeamMembersState({
    this.isLoading = false,
    this.isSaving = false,
    this.members = const [],
    this.errorMessage,
  });

  final bool isLoading;
  final bool isSaving;
  final List<TeamMember> members;
  final String? errorMessage;

  TeamMembersState copyWith({
    bool? isLoading,
    bool? isSaving,
    List<TeamMember>? members,
    String? errorMessage,
  }) {
    return TeamMembersState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      members: members ?? this.members,
      errorMessage: errorMessage,
    );
  }
}

final teamMembersControllerProvider =
    StateNotifierProvider<TeamMembersController, TeamMembersState>((ref) {
      final repository = ref.read(settingsRepositoryProvider);
      return TeamMembersController(repository);
    });

class TeamMembersController extends StateNotifier<TeamMembersState> {
  TeamMembersController(this._repository) : super(const TeamMembersState());

  final SettingsRepository _repository;

  Future<void> load({bool force = false}) async {
    if (!force && state.members.isNotEmpty) return;
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final members = await _repository.fetchTeamMembers();
      state = state.copyWith(
        isLoading: false,
        members: members,
        errorMessage: null,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<bool> inviteMember({
    required String email,
    required AppRole role,
  }) async {
    state = state.copyWith(isSaving: true, errorMessage: null);
    try {
      await _repository.inviteTeamMember(email: email, role: role);
      final members = await _repository.fetchTeamMembers();
      state = state.copyWith(
        isSaving: false,
        members: members,
        errorMessage: null,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> updateRole({
    required String memberId,
    required AppRole role,
  }) async {
    state = state.copyWith(isSaving: true, errorMessage: null);
    try {
      await _repository.updateTeamMemberRole(memberId: memberId, role: role);
      final members = await _repository.fetchTeamMembers();
      state = state.copyWith(
        isSaving: false,
        members: members,
        errorMessage: null,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> revokeInvite(String inviteId) async {
    state = state.copyWith(isSaving: true, errorMessage: null);
    try {
      await _repository.revokeTeamInvite(inviteId);
      final members = await _repository.fetchTeamMembers();
      state = state.copyWith(
        isSaving: false,
        members: members,
        errorMessage: null,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, errorMessage: e.toString());
      return false;
    }
  }
}
