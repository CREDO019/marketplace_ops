import 'package:marketplace_ops/core/localization/app_strings.dart';

enum OrderStatus {
  newOrder,
  preparing,
  shipped,
  delivered,
  reshipment,
  onHold,
  cancelled,
  returned,
}

extension OrderStatusX on OrderStatus {
  String get apiValue {
    switch (this) {
      case OrderStatus.newOrder:
        return 'new';
      case OrderStatus.preparing:
        return 'preparing';
      case OrderStatus.shipped:
        return 'shipped';
      case OrderStatus.delivered:
        return 'delivered';
      case OrderStatus.reshipment:
        return 'reshipment';
      case OrderStatus.onHold:
        return 'on_hold';
      case OrderStatus.cancelled:
        return 'cancelled';
      case OrderStatus.returned:
        return 'returned';
    }
  }

  String get displayName {
    switch (this) {
      case OrderStatus.newOrder:
        return AppStrings.t('Yeni');
      case OrderStatus.preparing:
        return AppStrings.t('İşleme Alındı');
      case OrderStatus.shipped:
        return AppStrings.t('Taşıma Durumunda');
      case OrderStatus.delivered:
        return AppStrings.t('Teslim Edildi');
      case OrderStatus.reshipment:
        return AppStrings.t('Yeniden Gönderim');
      case OrderStatus.onHold:
        return AppStrings.t('Askıda');
      case OrderStatus.cancelled:
        return AppStrings.t('İptal');
      case OrderStatus.returned:
        return AppStrings.t('İade');
    }
  }

  static OrderStatus fromString(String? value) {
    final normalized = value?.toLowerCase() ?? '';

    if (normalized.contains('new')) return OrderStatus.newOrder;
    if (normalized.contains('preparing')) return OrderStatus.preparing;
    if (normalized.contains('processing')) return OrderStatus.preparing;
    if (normalized.contains('shipped') ||
        normalized.contains('in_transit') ||
        normalized.contains('tasima') ||
        normalized.contains('taşıma')) {
      return OrderStatus.shipped;
    }
    if (normalized.contains('delivered')) return OrderStatus.delivered;
    if (normalized.contains('reship') ||
        normalized.contains('resend') ||
        normalized.contains('re_ship') ||
        (normalized.contains('yeniden') &&
            (normalized.contains('gonder') || normalized.contains('gönder')))) {
      return OrderStatus.reshipment;
    }
    if (normalized.contains('on_hold') ||
        normalized.contains('onhold') ||
        normalized.contains('hold') ||
        normalized.contains('suspend') ||
        normalized.contains('askida') ||
        normalized.contains('askıda') ||
        normalized.contains('pending_info') ||
        normalized.contains('pendinginfo')) {
      return OrderStatus.onHold;
    }
    if (normalized.contains('cancelled') || normalized.contains('canceled')) {
      return OrderStatus.cancelled;
    }
    if (normalized.contains('returned')) return OrderStatus.returned;

    return OrderStatus.newOrder;
  }
}
