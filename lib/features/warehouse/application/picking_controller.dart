import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/features/warehouse/infrastructure/models/picking_task.dart';
import 'package:marketplace_ops/features/warehouse/infrastructure/warehouse_repository.dart';
import 'package:marketplace_ops/shared/network/api_client_provider.dart';

class PickingState {
  final bool isLoading;
  final List<PickingTask> tasks;
  final String? errorMessage;

  const PickingState({
    this.isLoading = false,
    this.tasks = const [],
    this.errorMessage,
  });

  PickingState copyWith({
    bool? isLoading,
    List<PickingTask>? tasks,
    String? errorMessage,
  }) {
    return PickingState(
      isLoading: isLoading ?? this.isLoading,
      tasks: tasks ?? this.tasks,
      errorMessage: errorMessage,
    );
  }

  factory PickingState.initial() => const PickingState();
}

final warehouseRepositoryProvider = Provider<WarehouseRepository>((ref) {
  final client = ref.read(apiClientProvider);
  return WarehouseRepository(client);
});

final pickingControllerProvider =
    StateNotifierProvider<PickingController, PickingState>((ref) {
      final repo = ref.read(warehouseRepositoryProvider);
      return PickingController(repo);
    });

class PickingController extends StateNotifier<PickingState> {
  final WarehouseRepository _repository;

  PickingController(this._repository) : super(PickingState.initial());

  Future<void> loadQueue() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _repository.fetchPickingQueue();
      state = state.copyWith(isLoading: false, tasks: list);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }
}
