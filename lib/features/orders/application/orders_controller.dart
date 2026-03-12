// lib/features/orders/application/orders_controller.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/features/orders/infrastructure/models/order.dart';
import 'package:marketplace_ops/features/orders/infrastructure/models/order_stats.dart';
import 'package:marketplace_ops/features/orders/infrastructure/orders_repository.dart';
import 'package:marketplace_ops/shared/network/api_client_provider.dart';

class OrdersState {
  final bool isLoading;
  final List<Order> orders;
  final String? errorMessage;
  final OrderStats? stats;

  const OrdersState({
    this.isLoading = false,
    this.orders = const [],
    this.errorMessage,
    this.stats,
  });

  OrdersState copyWith({
    bool? isLoading,
    List<Order>? orders,
    String? errorMessage,
    OrderStats? stats,
  }) {
    return OrdersState(
      isLoading: isLoading ?? this.isLoading,
      orders: orders ?? this.orders,
      errorMessage: errorMessage,
      stats: stats ?? this.stats,
    );
  }

  factory OrdersState.initial() => const OrdersState();
}

final ordersRepositoryProvider = Provider<OrdersRepository>((ref) {
  final client = ref.read(apiClientProvider);
  return OrdersRepository(client);
});

final ordersControllerProvider =
    StateNotifierProvider<OrdersController, OrdersState>((ref) {
      final repo = ref.read(ordersRepositoryProvider);
      return OrdersController(repo);
    });

class OrdersController extends StateNotifier<OrdersState> {
  final OrdersRepository _repository;

  OrdersController(this._repository) : super(OrdersState.initial());

  Future<void> loadOrders({String? status, String? channel}) async {
    print(
      '📦 [OrdersController] Loading orders... (status=$status, channel=$channel)',
    );
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final list = await _repository.fetchOrders(
        status: status,
        channel: channel,
      );
      OrderStats? stats;
      try {
        stats = await _repository.fetchOrderStats();
      } catch (statsError, stackTrace) {
        print('⚠️ [OrdersController] Stats load failed: $statsError');
        print('📍 Stats stack trace:');
        print(stackTrace);
        // Sunucu istatistik vermezse eldeki listeden hesapla
        stats = OrderStats.fromOrderList(list);
      }

      print(
        '✅ [OrdersController] Orders loaded successfully: ${list.length} items',
      );
      state = state.copyWith(
        isLoading: false,
        orders: list,
        stats: stats,
      );
    } catch (e, stackTrace) {
      // ✅ Hataları konsola yazdır
      print('🔴 [OrdersController] Error loading orders: $e');
      print('📍 Stack trace:');
      print(stackTrace);

      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> refresh({String? status, String? channel}) {
    print('🔄 [OrdersController] Refreshing orders...');
    return loadOrders(status: status, channel: channel);
  }
}
