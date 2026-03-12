import 'package:marketplace_ops/core/localization/app_strings.dart';

enum ChannelStatus { connected, disconnected, error, syncing }

extension ChannelStatusX on ChannelStatus {
  String get displayName {
    switch (this) {
      case ChannelStatus.connected:
        return AppStrings.t('Bağlı');
      case ChannelStatus.disconnected:
        return AppStrings.t('Bağlı değil');
      case ChannelStatus.error:
        return AppStrings.t('Hata');
      case ChannelStatus.syncing:
        return AppStrings.t('Senkronize ediliyor');
    }
  }
}
