import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/features/analytics/infrastructure/analytics_repository.dart';
import 'package:marketplace_ops/features/analytics/infrastructure/models/alert_item.dart';
import 'package:marketplace_ops/features/analytics/infrastructure/models/kpi_card.dart';
import 'package:marketplace_ops/shared/network/api_client_provider.dart';

class AnalyticsState {
  final bool isLoading;
  final List<KpiCard> kpis;
  final List<AlertItem> alerts;
  final String? errorMessage;
  final AnalyticsRange range;

  const AnalyticsState({
    this.isLoading = false,
    this.kpis = const [],
    this.alerts = const [],
    this.errorMessage,
    this.range = AnalyticsRange.today,
  });

  AnalyticsState copyWith({
    bool? isLoading,
    List<KpiCard>? kpis,
    List<AlertItem>? alerts,
    String? errorMessage,
    AnalyticsRange? range,
  }) {
    return AnalyticsState(
      isLoading: isLoading ?? this.isLoading,
      kpis: kpis ?? this.kpis,
      alerts: alerts ?? this.alerts,
      errorMessage: errorMessage,
      range: range ?? this.range,
    );
  }

  factory AnalyticsState.initial() => const AnalyticsState();
}

final analyticsRepositoryProvider = Provider<AnalyticsRepository>((ref) {
  final client = ref.read(apiClientProvider);
  return AnalyticsRepository(client);
});

final analyticsControllerProvider =
    StateNotifierProvider<AnalyticsController, AnalyticsState>((ref) {
      final repo = ref.read(analyticsRepositoryProvider);
      return AnalyticsController(repo);
    });

class AnalyticsController extends StateNotifier<AnalyticsState> {
  final AnalyticsRepository _repository;

  AnalyticsController(this._repository) : super(AnalyticsState.initial());

  Future<void> load([AnalyticsRange? newRange]) async {
    final range = newRange ?? state.range;
    state = state.copyWith(isLoading: true, errorMessage: null, range: range);
    try {
      final (kpis, alerts) = await _repository.fetchAnalytics(range);
      state = state.copyWith(isLoading: false, kpis: kpis, alerts: alerts);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  void changeRange(AnalyticsRange range) {
    load(range);
  }
}
