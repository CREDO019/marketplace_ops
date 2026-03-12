// lib/features/shipping/application/shipping_controller.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/features/shipping/infrastructure/shipping_repository.dart';
import 'package:marketplace_ops/features/shipping/infrastructure/models/shipment.dart';
import 'package:marketplace_ops/shared/network/api_client_provider.dart';

class ShippingState {
  final bool isLoading;
  final List<Shipment> shipments;
  final Map<String, int> stats;
  final String? errorMessage;
  final ShipmentStatus? selectedStatus;
  final CargoCompany? selectedCarrier;
  final String searchQuery;

  const ShippingState({
    this.isLoading = false,
    this.shipments = const [],
    this.stats = const {},
    this.errorMessage,
    this.selectedStatus,
    this.selectedCarrier,
    this.searchQuery = '',
  });

  ShippingState copyWith({
    bool? isLoading,
    List<Shipment>? shipments,
    Map<String, int>? stats,
    String? errorMessage,
    ShipmentStatus? selectedStatus,
    CargoCompany? selectedCarrier,
    String? searchQuery,
    bool clearError = false,
    bool clearStatusFilter = false,
    bool clearCarrierFilter = false,
  }) {
    return ShippingState(
      isLoading: isLoading ?? this.isLoading,
      shipments: shipments ?? this.shipments,
      stats: stats ?? this.stats,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      selectedStatus: clearStatusFilter
          ? null
          : (selectedStatus ?? this.selectedStatus),
      selectedCarrier: clearCarrierFilter
          ? null
          : (selectedCarrier ?? this.selectedCarrier),
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  factory ShippingState.initial() => const ShippingState();
}

final shippingRepositoryProvider = Provider<ShippingRepository>((ref) {
  final client = ref.read(apiClientProvider);
  return ShippingRepository(client);
});

final shippingControllerProvider =
    StateNotifierProvider<ShippingController, ShippingState>((ref) {
      final repo = ref.read(shippingRepositoryProvider);
      return ShippingController(repo);
    });

class ShippingController extends StateNotifier<ShippingState> {
  final ShippingRepository _repository;

  ShippingController(this._repository) : super(ShippingState.initial());

  /// Kargo kayıtlarını yükle
  Future<void> loadShipments() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final shipments = await _repository.fetchShipments(
        status: state.selectedStatus,
        carrier: state.selectedCarrier,
        searchQuery: state.searchQuery,
      );

      // İstatistikleri de yükle
      final stats = await _repository.getShippingStats();

      state = state.copyWith(
        isLoading: false,
        shipments: shipments,
        stats: stats,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  /// Durum filtresini değiştir
  void setStatusFilter(ShipmentStatus? status) {
    state = state.copyWith(
      selectedStatus: status,
      clearStatusFilter: status == null,
    );
    loadShipments();
  }

  /// Kargo firması filtresini değiştir
  void setCarrierFilter(CargoCompany? carrier) {
    state = state.copyWith(
      selectedCarrier: carrier,
      clearCarrierFilter: carrier == null,
    );
    loadShipments();
  }

  /// Arama sorgusunu değiştir
  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
    loadShipments();
  }

  /// Filtreleri temizle
  void clearFilters() {
    state = state.copyWith(
      searchQuery: '',
      clearStatusFilter: true,
      clearCarrierFilter: true,
    );
    loadShipments();
  }

  /// Kargo etiketi oluştur
  Future<Shipment?> createLabel({
    required String orderId,
    required CargoCompany carrier,
    required double weight,
    String? desi,
  }) async {
    try {
      final request = CreateLabelRequest(
        orderId: orderId,
        carrier: carrier,
        weight: weight,
        desi: desi,
      );

      final shipment = await _repository.createLabel(request);

      // Listeyi güncelle
      await loadShipments();

      return shipment;
    } catch (e) {
      state = state.copyWith(errorMessage: 'Etiket oluşturulamadı: $e');
      return null;
    }
  }

  /// Siparişi kargoya ver
  Future<Shipment?> shipOrder({
    required String orderId,
    required CargoCompany carrier,
    required String trackingNumber,
    double? weight,
    String? desi,
  }) async {
    try {
      final shipment = await _repository.shipOrder(
        orderId: orderId,
        carrier: carrier,
        trackingNumber: trackingNumber,
        weight: weight,
        desi: desi,
      );

      // Listeyi güncelle
      await loadShipments();

      return shipment;
    } catch (e) {
      state = state.copyWith(errorMessage: 'Kargo verilemedi: $e');
      return null;
    }
  }

  /// Takip numarasını güncelle
  Future<bool> updateTracking({
    required String shipmentId,
    required String trackingNumber,
  }) async {
    try {
      final request = UpdateTrackingRequest(
        shipmentId: shipmentId,
        trackingNumber: trackingNumber,
      );

      await _repository.updateTracking(request);

      // Listeyi güncelle
      await loadShipments();

      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: 'Takip no güncellenemedi: $e');
      return false;
    }
  }

  /// Kargo durumunu güncelle
  Future<bool> updateShipmentStatus({
    required String shipmentId,
    required ShipmentStatus status,
  }) async {
    try {
      await _repository.updateShipmentStatus(
        shipmentId: shipmentId,
        status: status,
      );

      // Listeyi güncelle
      await loadShipments();

      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: 'Durum güncellenemedi: $e');
      return false;
    }
  }

  /// Kargo etiketini indir
  Future<String?> downloadLabel(String shipmentId) async {
    try {
      final url = await _repository.downloadLabel(shipmentId);
      return url;
    } catch (e) {
      state = state.copyWith(errorMessage: 'Etiket indirilemedi: $e');
      return null;
    }
  }

  /// Toplu etiket oluştur
  Future<List<Shipment>> createBulkLabels(
    List<CreateLabelRequest> requests,
  ) async {
    try {
      final shipments = await _repository.createBulkLabels(requests);

      // Listeyi güncelle
      await loadShipments();

      return shipments;
    } catch (e) {
      state = state.copyWith(errorMessage: 'Toplu etiket oluşturulamadı: $e');
      return [];
    }
  }

  /// Belirli bir sipariş için kargo kaydını getir
  Future<Shipment?> getShipmentByOrderId(String orderId) async {
    try {
      return await _repository.getShipmentByOrderId(orderId);
    } catch (e) {
      return null;
    }
  }
}
