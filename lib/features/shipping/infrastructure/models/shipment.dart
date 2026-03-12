// lib/features/shipping/infrastructure/models/shipment.dart

import 'package:marketplace_ops/core/localization/app_strings.dart';

enum ShipmentStatus {
  pending, // Etiket bekliyor
  labelCreated, // Etiket oluşturuldu
  pickedUp, // Kargo toplandı
  inTransit, // Yolda
  delivered, // Teslim edildi
  returned, // İade edildi
  cancelled, // İptal edildi
}

extension ShipmentStatusX on ShipmentStatus {
  String get displayName {
    switch (this) {
      case ShipmentStatus.pending:
        return AppStrings.t('Beklemede');
      case ShipmentStatus.labelCreated:
        return AppStrings.t('Etiket Oluşturuldu');
      case ShipmentStatus.pickedUp:
        return AppStrings.t('Toplandı');
      case ShipmentStatus.inTransit:
        return AppStrings.t('Yolda');
      case ShipmentStatus.delivered:
        return AppStrings.t('Teslim Edildi');
      case ShipmentStatus.returned:
        return AppStrings.t('İade');
      case ShipmentStatus.cancelled:
        return AppStrings.t('İptal');
    }
  }

  static ShipmentStatus fromString(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return ShipmentStatus.pending;
      case 'label_created':
      case 'labelcreated':
        return ShipmentStatus.labelCreated;
      case 'picked_up':
      case 'pickedup':
        return ShipmentStatus.pickedUp;
      case 'in_transit':
      case 'intransit':
        return ShipmentStatus.inTransit;
      case 'delivered':
        return ShipmentStatus.delivered;
      case 'returned':
        return ShipmentStatus.returned;
      case 'cancelled':
        return ShipmentStatus.cancelled;
      default:
        return ShipmentStatus.pending;
    }
  }
}

enum CargoCompany {
  mng,
  yurtici,
  aras,
  ptt,
  ups,
  dhl,
  fedex,
  trendyolExpress,
  hepsijet,
  other,
}

extension CargoCompanyX on CargoCompany {
  String get displayName {
    switch (this) {
      case CargoCompany.mng:
        return AppStrings.t('MNG Kargo');
      case CargoCompany.yurtici:
        return AppStrings.t('Yurtiçi Kargo');
      case CargoCompany.aras:
        return AppStrings.t('Aras Kargo');
      case CargoCompany.ptt:
        return AppStrings.t('PTT Kargo');
      case CargoCompany.ups:
        return 'UPS';
      case CargoCompany.dhl:
        return 'DHL';
      case CargoCompany.fedex:
        return 'FedEx';
      case CargoCompany.trendyolExpress:
        return AppStrings.t('Trendyol Express');
      case CargoCompany.hepsijet:
        return AppStrings.t('HepsiJet');
      case CargoCompany.other:
        return AppStrings.t('Diğer');
    }
  }

  String get code {
    switch (this) {
      case CargoCompany.mng:
        return 'MNG';
      case CargoCompany.yurtici:
        return 'YURTICI';
      case CargoCompany.aras:
        return 'ARAS';
      case CargoCompany.ptt:
        return 'PTT';
      case CargoCompany.ups:
        return 'UPS';
      case CargoCompany.dhl:
        return 'DHL';
      case CargoCompany.fedex:
        return 'FEDEX';
      case CargoCompany.trendyolExpress:
        return 'TRENDYOL_EXPRESS';
      case CargoCompany.hepsijet:
        return 'HEPSIJET';
      case CargoCompany.other:
        return 'OTHER';
    }
  }

  static CargoCompany fromString(String carrier) {
    final normalized = carrier.toUpperCase().replaceAll(' ', '_');
    switch (normalized) {
      case 'MNG':
      case 'MNG_KARGO':
        return CargoCompany.mng;
      case 'YURTICI':
      case 'YURTICI_KARGO':
        return CargoCompany.yurtici;
      case 'ARAS':
      case 'ARAS_KARGO':
        return CargoCompany.aras;
      case 'PTT':
      case 'PTT_KARGO':
        return CargoCompany.ptt;
      case 'UPS':
        return CargoCompany.ups;
      case 'DHL':
        return CargoCompany.dhl;
      case 'FEDEX':
        return CargoCompany.fedex;
      case 'TRENDYOL_EXPRESS':
        return CargoCompany.trendyolExpress;
      case 'HEPSIJET':
        return CargoCompany.hepsijet;
      default:
        return CargoCompany.other;
    }
  }
}

class Shipment {
  final String id;
  final String orderId;
  final String orderNo;
  final CargoCompany carrier;
  final String? trackingNumber;
  final ShipmentStatus status;
  final DateTime? shippedAt;
  final DateTime? deliveredAt;
  final DateTime createdAt;
  final String? labelUrl;
  final String? customerName;
  final String? customerAddress;
  final double? weight;
  final String? desi;
  final Map<String, dynamic>? metadata;

  Shipment({
    required this.id,
    required this.orderId,
    required this.orderNo,
    required this.carrier,
    this.trackingNumber,
    required this.status,
    this.shippedAt,
    this.deliveredAt,
    required this.createdAt,
    this.labelUrl,
    this.customerName,
    this.customerAddress,
    this.weight,
    this.desi,
    this.metadata,
  });

  factory Shipment.fromJson(Map<String, dynamic> json) {
    return Shipment(
      id: json['id'].toString(),
      orderId: json['orderId'].toString(),
      orderNo: json['orderNo'] as String? ?? '',
      carrier: CargoCompanyX.fromString(json['carrier'] as String? ?? 'OTHER'),
      trackingNumber: json['trackingNumber'] as String?,
      status: ShipmentStatusX.fromString(
        json['status'] as String? ?? 'pending',
      ),
      shippedAt: json['shippedAt'] != null
          ? DateTime.tryParse(json['shippedAt'] as String)
          : null,
      deliveredAt: json['deliveredAt'] != null
          ? DateTime.tryParse(json['deliveredAt'] as String)
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      labelUrl: json['labelUrl'] as String?,
      customerName: json['customerName'] as String?,
      customerAddress: json['customerAddress'] as String?,
      weight: json['weight'] != null
          ? double.tryParse(json['weight'].toString())
          : null,
      desi: json['desi'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'orderId': orderId,
      'orderNo': orderNo,
      'carrier': carrier.code,
      'trackingNumber': trackingNumber,
      'status': status.name,
      'shippedAt': shippedAt?.toIso8601String(),
      'deliveredAt': deliveredAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'labelUrl': labelUrl,
      'customerName': customerName,
      'customerAddress': customerAddress,
      'weight': weight,
      'desi': desi,
      'metadata': metadata,
    };
  }

  Shipment copyWith({
    String? id,
    String? orderId,
    String? orderNo,
    CargoCompany? carrier,
    String? trackingNumber,
    ShipmentStatus? status,
    DateTime? shippedAt,
    DateTime? deliveredAt,
    DateTime? createdAt,
    String? labelUrl,
    String? customerName,
    String? customerAddress,
    double? weight,
    String? desi,
    Map<String, dynamic>? metadata,
  }) {
    return Shipment(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      orderNo: orderNo ?? this.orderNo,
      carrier: carrier ?? this.carrier,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      status: status ?? this.status,
      shippedAt: shippedAt ?? this.shippedAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      createdAt: createdAt ?? this.createdAt,
      labelUrl: labelUrl ?? this.labelUrl,
      customerName: customerName ?? this.customerName,
      customerAddress: customerAddress ?? this.customerAddress,
      weight: weight ?? this.weight,
      desi: desi ?? this.desi,
      metadata: metadata ?? this.metadata,
    );
  }
}

// Kargo etiket oluşturma request modeli
class CreateLabelRequest {
  final String orderId;
  final CargoCompany carrier;
  final double weight;
  final String? desi;
  final Map<String, dynamic>? metadata;

  CreateLabelRequest({
    required this.orderId,
    required this.carrier,
    required this.weight,
    this.desi,
    this.metadata,
  });

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'carrier': carrier.code,
      'weight': weight,
      'desi': desi,
      'metadata': metadata,
    };
  }
}

// Takip numarası güncelleme request modeli
class UpdateTrackingRequest {
  final String shipmentId;
  final String trackingNumber;

  UpdateTrackingRequest({
    required this.shipmentId,
    required this.trackingNumber,
  });

  Map<String, dynamic> toJson() {
    return {'shipmentId': shipmentId, 'trackingNumber': trackingNumber};
  }
}
