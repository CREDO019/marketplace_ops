import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/features/warehouse/application/picking_controller.dart';
import 'package:marketplace_ops/features/warehouse/infrastructure/models/stock_movement.dart';
import 'package:marketplace_ops/features/warehouse/infrastructure/warehouse_repository.dart';

class StockHistoryState {
  final bool isLoading;
  final List<StockMovement> movements;
  final String? errorMessage;

  const StockHistoryState({
    this.isLoading = false,
    this.movements = const [],
    this.errorMessage,
  });

  StockHistoryState copyWith({
    bool? isLoading,
    List<StockMovement>? movements,
    String? errorMessage,
  }) {
    return StockHistoryState(
      isLoading: isLoading ?? this.isLoading,
      movements: movements ?? this.movements,
      errorMessage: errorMessage,
    );
  }

  factory StockHistoryState.initial() => const StockHistoryState();
}

final stockHistoryControllerProvider =
    StateNotifierProvider<StockHistoryController, StockHistoryState>((ref) {
      final repo = ref.read(warehouseRepositoryProvider);
      return StockHistoryController(repo);
    });

class StockHistoryController extends StateNotifier<StockHistoryState> {
  final WarehouseRepository _repository;

  StockHistoryController(this._repository) : super(StockHistoryState.initial());

  Future<void> loadForProduct(String productId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _repository.fetchStockMovements(productId);
      state = state.copyWith(isLoading: false, movements: list);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }
}
