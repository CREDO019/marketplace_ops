import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/features/billing/infrastructure/billing_repository.dart';
import 'package:marketplace_ops/features/billing/infrastructure/models/invoice.dart';
import 'package:marketplace_ops/shared/network/api_client_provider.dart';

class BillingState {
  final bool isLoading;
  final List<Invoice> invoices;
  final String? errorMessage;
  final InvoiceStatus? selectedStatus;

  const BillingState({
    this.isLoading = false,
    this.invoices = const [],
    this.errorMessage,
    this.selectedStatus,
  });

  BillingState copyWith({
    bool? isLoading,
    List<Invoice>? invoices,
    String? errorMessage,
    InvoiceStatus? selectedStatus,
    bool clearSelectedStatus = false,
  }) {
    return BillingState(
      isLoading: isLoading ?? this.isLoading,
      invoices: invoices ?? this.invoices,
      errorMessage: errorMessage,
      selectedStatus: clearSelectedStatus
          ? null
          : selectedStatus ?? this.selectedStatus,
    );
  }

  factory BillingState.initial() => const BillingState();
}

final billingRepositoryProvider = Provider<BillingRepository>((ref) {
  final client = ref.read(apiClientProvider);
  return BillingRepository(client);
});

final billingControllerProvider =
    StateNotifierProvider<BillingController, BillingState>((ref) {
      final repo = ref.read(billingRepositoryProvider);
      return BillingController(repo);
    });

class BillingController extends StateNotifier<BillingState> {
  final BillingRepository _repository;

  BillingController(this._repository) : super(BillingState.initial());

  Future<void> load() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _repository.fetchInvoices();
      state = state.copyWith(isLoading: false, invoices: list);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  void changeFilter(InvoiceStatus? status) {
    if (status == null) {
      state = state.copyWith(clearSelectedStatus: true);
      return;
    }
    state = state.copyWith(selectedStatus: status);
  }
}
