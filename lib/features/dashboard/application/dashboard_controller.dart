import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/features/dashboard/infrastructure/dashboard_repository.dart';
import 'package:marketplace_ops/features/dashboard/infrastructure/models/dashboard_activity.dart';
import 'package:marketplace_ops/features/dashboard/infrastructure/models/dashboard_summary.dart';
import 'package:marketplace_ops/features/dashboard/infrastructure/models/low_stock_item.dart';
import 'package:marketplace_ops/features/dashboard/infrastructure/models/marketplace_status.dart';
import 'package:marketplace_ops/features/dashboard/infrastructure/models/sales_chart_point.dart';
import 'package:marketplace_ops/features/dashboard/infrastructure/models/top_selling_product.dart';
import 'package:marketplace_ops/features/orders/infrastructure/models/order.dart';
import 'package:marketplace_ops/shared/network/api_client_provider.dart';

class DashboardState {
  final bool isLoading;
  final DashboardSummary? summary;
  final List<SalesChartPoint> chartPoints;
  final List<Order> recentOrders;
  final List<LowStockItem> lowStockItems;
  final List<MarketplaceStatus> marketplaceStatuses;
  final List<DashboardActivity> activities;
  final List<TopSellingProduct> topSellingProducts;
  final String? errorMessage;

  const DashboardState({
    this.isLoading = false,
    this.summary,
    this.chartPoints = const [],
    this.recentOrders = const [],
    this.lowStockItems = const [],
    this.marketplaceStatuses = const [],
    this.activities = const [],
    this.topSellingProducts = const [],
    this.errorMessage,
  });

  DashboardState copyWith({
    bool? isLoading,
    DashboardSummary? summary,
    List<SalesChartPoint>? chartPoints,
    List<Order>? recentOrders,
    List<LowStockItem>? lowStockItems,
    List<MarketplaceStatus>? marketplaceStatuses,
    List<DashboardActivity>? activities,
    List<TopSellingProduct>? topSellingProducts,
    String? errorMessage,
  }) {
    return DashboardState(
      isLoading: isLoading ?? this.isLoading,
      summary: summary ?? this.summary,
      chartPoints: chartPoints ?? this.chartPoints,
      recentOrders: recentOrders ?? this.recentOrders,
      lowStockItems: lowStockItems ?? this.lowStockItems,
      marketplaceStatuses: marketplaceStatuses ?? this.marketplaceStatuses,
      activities: activities ?? this.activities,
      topSellingProducts: topSellingProducts ?? this.topSellingProducts,
      errorMessage: errorMessage,
    );
  }

  factory DashboardState.initial() => const DashboardState();
}

// Repository provider
final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  final client = ref.read(apiClientProvider);
  return DashboardRepository(client);
});

// Controller provider
final dashboardControllerProvider =
    StateNotifierProvider<DashboardController, DashboardState>((ref) {
      final repo = ref.read(dashboardRepositoryProvider);
      return DashboardController(repo);
    });

class DashboardController extends StateNotifier<DashboardState> {
  final DashboardRepository _repository;

  DashboardController(this._repository) : super(DashboardState.initial());

  Future<void> loadDashboard() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      // Sıralı fetch ile her hata kontrol altında kalsın, eşzamanlı çağrıların
      // unhandled exception üretmesini önler.
      final summary = await _repository.fetchSummary();
      final chart = await _repository.fetchOrdersChart();
      final recentOrders = await _repository.fetchRecentOrders(limit: 6);
      final lowStock = await _repository.fetchLowStockItems(limit: 6);
      final marketplaces = await _repository.fetchMarketplaceStatuses();
      final activities = await _repository.fetchActivities(limit: 8);
      final topSelling = await _repository.fetchTopSelling(limit: 5);

      state = state.copyWith(
        isLoading: false,
        summary: summary,
        chartPoints: chart,
        recentOrders: recentOrders,
        lowStockItems: lowStock,
        marketplaceStatuses: marketplaces,
        activities: activities,
        topSellingProducts: topSelling,
        errorMessage: null,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> refresh() => loadDashboard();
}
