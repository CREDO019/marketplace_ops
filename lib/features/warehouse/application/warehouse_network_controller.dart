import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/features/warehouse/application/picking_controller.dart';
import 'package:marketplace_ops/features/warehouse/infrastructure/models/product_warehouse_stock.dart';
import 'package:marketplace_ops/features/warehouse/infrastructure/models/warehouse_overview.dart';
import 'package:marketplace_ops/features/warehouse/infrastructure/warehouse_repository.dart';

class WarehouseNetworkState {
  final bool isLoading;
  final List<WarehouseOverview> warehouses;
  final String? errorMessage;

  const WarehouseNetworkState({
    this.isLoading = false,
    this.warehouses = const [],
    this.errorMessage,
  });

  WarehouseNetworkState copyWith({
    bool? isLoading,
    List<WarehouseOverview>? warehouses,
    String? errorMessage,
  }) {
    return WarehouseNetworkState(
      isLoading: isLoading ?? this.isLoading,
      warehouses: warehouses ?? this.warehouses,
      errorMessage: errorMessage,
    );
  }

  factory WarehouseNetworkState.initial() => const WarehouseNetworkState();
}

final warehouseNetworkControllerProvider =
    StateNotifierProvider<WarehouseNetworkController, WarehouseNetworkState>((
      ref,
    ) {
      final repo = ref.read(warehouseRepositoryProvider);
      return WarehouseNetworkController(repo);
    });

final productWarehouseStocksProvider =
    FutureProvider.family<List<ProductWarehouseStock>, String>((
      ref,
      productId,
    ) {
      final repo = ref.read(warehouseRepositoryProvider);
      return repo.fetchProductWarehouseStocks(productId);
    });

class WarehouseNetworkController extends StateNotifier<WarehouseNetworkState> {
  WarehouseNetworkController(this._repository)
    : super(WarehouseNetworkState.initial());

  final WarehouseRepository _repository;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final warehouses = await _repository.fetchWarehouseOverview();
      state = state.copyWith(
        isLoading: false,
        warehouses: warehouses,
        errorMessage: null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<WarehouseOverview?> createWarehouse({
    required String code,
    required String name,
    required String warehouseType,
    String city = '',
    String country = 'Türkiye',
    String address = '',
    bool isDefault = false,
  }) async {
    try {
      final created = await _repository.createWarehouse(
        code: code,
        name: name,
        warehouseType: warehouseType,
        city: city,
        country: country,
        address: address,
        isDefault: isDefault,
      );

      final next = [
        created,
        ...state.warehouses
            .where((warehouse) => warehouse.id != created.id)
            .map(
              (warehouse) => created.isDefault && warehouse.isDefault
                  ? warehouse.copyWith(isDefault: false)
                  : warehouse,
            ),
      ]..sort(_compareWarehousePriority);

      state = state.copyWith(warehouses: next, errorMessage: null);
      return created;
    } catch (e) {
      state = state.copyWith(
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return null;
    }
  }

  int _compareWarehousePriority(WarehouseOverview a, WarehouseOverview b) {
    if (a.isDefault != b.isDefault) {
      return a.isDefault ? -1 : 1;
    }
    if (a.priority != b.priority) {
      return a.priority.compareTo(b.priority);
    }
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }
}
