import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/features/warehouse/application/picking_controller.dart';
import 'package:marketplace_ops/features/warehouse/infrastructure/models/stock_count_session.dart';
import 'package:marketplace_ops/features/warehouse/infrastructure/warehouse_repository.dart';

class StockCountState {
  final bool isLoading;
  final bool isSaving;
  final StockCountSession? session;
  final String searchQuery;
  final String? errorMessage;

  const StockCountState({
    this.isLoading = false,
    this.isSaving = false,
    this.session,
    this.searchQuery = '',
    this.errorMessage,
  });

  StockCountState copyWith({
    bool? isLoading,
    bool? isSaving,
    StockCountSession? session,
    String? searchQuery,
    String? errorMessage,
  }) {
    return StockCountState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      session: session ?? this.session,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: errorMessage,
    );
  }

  factory StockCountState.initial() => const StockCountState();
}

final stockCountControllerProvider =
    StateNotifierProvider<StockCountController, StockCountState>((ref) {
      final repo = ref.read(warehouseRepositoryProvider);
      return StockCountController(repo);
    });

class StockCountController extends StateNotifier<StockCountState> {
  StockCountController(this._repository) : super(StockCountState.initial());

  final WarehouseRepository _repository;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final session = await _repository.fetchStockCountSession();
      state = state.copyWith(
        isLoading: false,
        session: session,
        errorMessage: null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void adjustCount(String lineId, int delta) {
    final session = state.session;
    if (session == null || session.status == 'reconciled') return;

    final nextLines = session.lines
        .map((line) {
          if (line.id != lineId) return line;
          final nextQty = (line.countedQty + delta).clamp(0, 999999);
          return line.copyWith(countedQty: nextQty);
        })
        .toList(growable: false);

    state = state.copyWith(
      session: session.copyWith(
        lines: nextLines,
        status: session.status == 'draft' ? 'counting' : session.status,
      ),
    );
  }

  Future<bool> save() async {
    final session = state.session;
    if (session == null || state.isSaving) return false;

    state = state.copyWith(isSaving: true, errorMessage: null);
    try {
      final saved = await _repository.saveStockCountSession(session);
      state = state.copyWith(
        isSaving: false,
        session: saved,
        errorMessage: null,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }
}
