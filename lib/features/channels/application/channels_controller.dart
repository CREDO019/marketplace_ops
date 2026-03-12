import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/features/channels/infrastructure/channels_repository.dart';
import 'package:marketplace_ops/features/channels/infrastructure/models/channel.dart';
import 'package:marketplace_ops/features/channels/infrastructure/models/channel_status.dart';
import 'package:marketplace_ops/shared/network/api_client_provider.dart';

class ChannelsState {
  final bool isLoading;
  final List<Channel> channels;
  final String? errorMessage;

  const ChannelsState({
    this.isLoading = false,
    this.channels = const [],
    this.errorMessage,
  });

  ChannelsState copyWith({
    bool? isLoading,
    List<Channel>? channels,
    String? errorMessage,
  }) {
    return ChannelsState(
      isLoading: isLoading ?? this.isLoading,
      channels: channels ?? this.channels,
      errorMessage: errorMessage,
    );
  }

  factory ChannelsState.initial() => const ChannelsState();
}

final channelsRepositoryProvider = Provider<ChannelsRepository>((ref) {
  final client = ref.read(apiClientProvider);
  return ChannelsRepository(client);
});

final channelsControllerProvider =
    StateNotifierProvider<ChannelsController, ChannelsState>((ref) {
      final repo = ref.read(channelsRepositoryProvider);
      return ChannelsController(repo);
    });

class ChannelsController extends StateNotifier<ChannelsState> {
  final ChannelsRepository _repository;

  ChannelsController(this._repository) : super(ChannelsState.initial());

  Future<void> loadChannels() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _repository.fetchChannels();
      state = state.copyWith(isLoading: false, channels: list);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<bool> testConnection(String channelId) async {
    try {
      return await _repository.testConnection(channelId);
    } catch (_) {
      return false;
    }
  }

  Future<bool> addChannel({
    required String name,
    required String type,
    required ChannelStatus status,
    required bool isActive,
  }) async {
    try {
      final created = await _repository.createChannel(
        name: name,
        type: type,
        status: status,
        isActive: isActive,
      );
      state = state.copyWith(channels: [created, ...state.channels]);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> updateChannel({
    required String id,
    required String name,
    required String type,
    required ChannelStatus status,
    required bool isActive,
  }) async {
    try {
      final updated = await _repository.updateChannel(
        id: id,
        name: name,
        type: type,
        status: status,
        isActive: isActive,
      );

      final next = state.channels
          .map((c) => c.id == id ? updated : c)
          .toList(growable: false);
      state = state.copyWith(channels: next);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> deleteChannel(String id) async {
    try {
      await _repository.deleteChannel(id);
      final next = state.channels
          .where((c) => c.id != id)
          .toList(growable: false);
      state = state.copyWith(channels: next);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }
}
