import 'package:marketplace_ops/core/localization/app_strings.dart';

enum AppRole { owner, admin, manager, operator, viewer }

enum AppPermission {
  viewDashboard,
  viewOrders,
  manageOrders,
  viewProducts,
  manageProducts,
  viewShipping,
  manageShipping,
  viewWarehouses,
  manageWarehouses,
  performStockCount,
  performPicking,
  viewChannels,
  manageChannels,
  viewSettings,
  manageTeamMembers,
  manageCompanySettings,
  manageSecuritySettings,
  viewAnalytics,
  viewBilling,
}

extension AppRoleX on AppRole {
  String get displayName {
    switch (this) {
      case AppRole.owner:
        return AppStrings.t('Kurucu');
      case AppRole.admin:
        return AppStrings.t('Yönetici');
      case AppRole.manager:
        return AppStrings.t('Operasyon müdürü');
      case AppRole.operator:
        return AppStrings.t('Operatör');
      case AppRole.viewer:
        return AppStrings.t('Gözlemci');
    }
  }

  static AppRole fromString(String? value) {
    switch ((value ?? '').trim().toLowerCase()) {
      case 'owner':
      case 'founder':
      case 'super_admin':
      case 'superadmin':
        return AppRole.owner;
      case 'admin':
      case 'administrator':
        return AppRole.admin;
      case 'manager':
      case 'operations_manager':
      case 'operations-manager':
      case 'supervisor':
        return AppRole.manager;
      case 'operator':
      case 'warehouse':
      case 'warehouse_operator':
      case 'picker':
      case 'staff':
        return AppRole.operator;
      case 'viewer':
      case 'read_only':
      case 'readonly':
      case 'observer':
        return AppRole.viewer;
      default:
        return AppRole.owner;
    }
  }

  bool hasPermission(AppPermission permission) {
    switch (this) {
      case AppRole.owner:
        return true;
      case AppRole.admin:
        return permission != AppPermission.manageSecuritySettings;
      case AppRole.manager:
        return {
          AppPermission.viewDashboard,
          AppPermission.viewOrders,
          AppPermission.manageOrders,
          AppPermission.viewProducts,
          AppPermission.manageProducts,
          AppPermission.viewShipping,
          AppPermission.manageShipping,
          AppPermission.viewWarehouses,
          AppPermission.manageWarehouses,
          AppPermission.performStockCount,
          AppPermission.performPicking,
          AppPermission.viewChannels,
          AppPermission.viewSettings,
          AppPermission.viewAnalytics,
        }.contains(permission);
      case AppRole.operator:
        return {
          AppPermission.viewDashboard,
          AppPermission.viewOrders,
          AppPermission.manageOrders,
          AppPermission.viewProducts,
          AppPermission.viewShipping,
          AppPermission.manageShipping,
          AppPermission.viewWarehouses,
          AppPermission.performStockCount,
          AppPermission.performPicking,
          AppPermission.viewSettings,
        }.contains(permission);
      case AppRole.viewer:
        return {
          AppPermission.viewDashboard,
          AppPermission.viewOrders,
          AppPermission.viewProducts,
          AppPermission.viewShipping,
          AppPermission.viewWarehouses,
          AppPermission.viewSettings,
        }.contains(permission);
    }
  }
}

extension AppPermissionX on AppPermission {
  String get label {
    switch (this) {
      case AppPermission.viewDashboard:
        return AppStrings.t('Panel görüntüleme');
      case AppPermission.viewOrders:
        return AppStrings.t('Sipariş görüntüleme');
      case AppPermission.manageOrders:
        return AppStrings.t('Sipariş yönetimi');
      case AppPermission.viewProducts:
        return AppStrings.t('Ürün görüntüleme');
      case AppPermission.manageProducts:
        return AppStrings.t('Ürün yönetimi');
      case AppPermission.viewShipping:
        return AppStrings.t('Kargo görüntüleme');
      case AppPermission.manageShipping:
        return AppStrings.t('Kargo operasyonu');
      case AppPermission.viewWarehouses:
        return AppStrings.t('Depo görüntüleme');
      case AppPermission.manageWarehouses:
        return AppStrings.t('Depo yönetimi');
      case AppPermission.performStockCount:
        return AppStrings.t('Stok sayımı');
      case AppPermission.performPicking:
        return AppStrings.t('Toplama operasyonu');
      case AppPermission.viewChannels:
        return AppStrings.t('Kanal görüntüleme');
      case AppPermission.manageChannels:
        return AppStrings.t('Kanal yönetimi');
      case AppPermission.viewSettings:
        return AppStrings.t('Ayar görüntüleme');
      case AppPermission.manageTeamMembers:
        return AppStrings.t('Ekip ve rol yönetimi');
      case AppPermission.manageCompanySettings:
        return AppStrings.t('Firma ayarları');
      case AppPermission.manageSecuritySettings:
        return AppStrings.t('Güvenlik ayarları');
      case AppPermission.viewAnalytics:
        return AppStrings.t('Analitik görüntüleme');
      case AppPermission.viewBilling:
        return AppStrings.t('Fatura merkezi');
    }
  }

  String get deniedDescription {
    switch (this) {
      case AppPermission.manageWarehouses:
        return AppStrings.t(
          'Bu işlem depo yönetim yetkisi gerektirir. Depo oluşturma ve varsayılan yapı değiştirme yalnızca yetkili rollerde açıktır.',
        );
      case AppPermission.manageProducts:
        return AppStrings.t(
          'Bu işlem ürün yönetim yetkisi gerektirir. Ürün ekleme ve düzenleme yalnızca yetkili rollerde açıktır.',
        );
      case AppPermission.manageChannels:
        return AppStrings.t(
          'Bu işlem kanal yönetim yetkisi gerektirir. Entegrasyon ekleme, silme ve düzenleme yalnızca yetkili rollerde açıktır.',
        );
      case AppPermission.manageCompanySettings:
        return AppStrings.t(
          'Bu alan firma ve belge yapılandırmasını değiştirir. Yalnızca yönetim rolündeki kullanıcılar erişebilir.',
        );
      case AppPermission.manageSecuritySettings:
        return AppStrings.t(
          'Bu alan güvenlik politikalarını değiştirir. Yalnızca kurucu veya güvenlik yetkisine sahip kullanıcılar erişebilir.',
        );
      case AppPermission.manageTeamMembers:
        return AppStrings.t(
          'Bu alan ekip üyelerini ve rollerini yönetir. Yalnızca owner veya admin rolü erişebilir.',
        );
      case AppPermission.performStockCount:
        return AppStrings.t(
          'Bu alan sayım sonucu üretir ve stok mutasyonu başlatabilir. Operasyon yetkisi gerekir.',
        );
      case AppPermission.performPicking:
        return AppStrings.t(
          'Bu alan toplama görevlerini yönetir. Operasyon yetkisi gerekir.',
        );
      case AppPermission.viewChannels:
        return AppStrings.t(
          'Kanal entegrasyonları hassas bağlantı bilgileri içerebilir. Bu görünüm yalnızca yetkili rollerde açıktır.',
        );
      case AppPermission.viewAnalytics:
        return AppStrings.t(
          'Bu alan performans ve finans eğilimlerini içerir. Analitik görünümü yalnızca yetkili rollerde açıktır.',
        );
      case AppPermission.viewBilling:
        return AppStrings.t(
          'Bu alan fatura ve e-belge akışlarını içerir. Faturalama görünümü yalnızca yetkili rollerde açıktır.',
        );
      default:
        return AppStrings.t(
          'Bu işlem için gerekli rol yetkisi mevcut değil. Erişim matrisini yönetici hesabından güncelle.',
        );
    }
  }
}
