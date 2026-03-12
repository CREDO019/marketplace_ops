import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:marketplace_ops/core/localization/app_strings.dart';

class DeviceSecurityStatus {
  const DeviceSecurityStatus({
    required this.isDeviceSupported,
    required this.canCheckBiometrics,
    required this.availableBiometrics,
  });

  final bool isDeviceSupported;
  final bool canCheckBiometrics;
  final List<BiometricType> availableBiometrics;

  bool get canUseBiometrics =>
      isDeviceSupported && canCheckBiometrics && availableBiometrics.isNotEmpty;

  String get summaryLabel {
    if (!isDeviceSupported) {
      return AppStrings.t('Bu cihaz biyometrik güvenliği desteklemiyor.');
    }
    if (!canCheckBiometrics || availableBiometrics.isEmpty) {
      return AppStrings.t(
        'Cihaz desteği var ama kayıtlı parmak izi / yüz doğrulama bulunamadı.',
      );
    }

    final hasFace = availableBiometrics.contains(BiometricType.face);
    final hasFingerprint = availableBiometrics.contains(
      BiometricType.fingerprint,
    );

    if (hasFace && hasFingerprint) {
      return AppStrings.t('Face ID / Touch ID veya parmak izi hazır.');
    }
    if (hasFace) {
      return AppStrings.t('Yüz doğrulama hazır.');
    }
    if (hasFingerprint) {
      return AppStrings.t('Parmak izi doğrulama hazır.');
    }
    return AppStrings.t('Biyometrik doğrulama hazır.');
  }
}

final deviceSecurityServiceProvider = Provider<DeviceSecurityService>((ref) {
  return DeviceSecurityService(LocalAuthentication());
});

final deviceSecurityStatusProvider = FutureProvider<DeviceSecurityStatus>((
  ref,
) async {
  return ref.read(deviceSecurityServiceProvider).checkAvailability();
});

class DeviceSecurityService {
  DeviceSecurityService(this._localAuth);

  final LocalAuthentication _localAuth;

  Future<DeviceSecurityStatus> checkAvailability() async {
    try {
      final isSupported = await _localAuth.isDeviceSupported();
      final canCheckBiometrics = await _localAuth.canCheckBiometrics;
      final biometrics = await _localAuth.getAvailableBiometrics();

      return DeviceSecurityStatus(
        isDeviceSupported: isSupported,
        canCheckBiometrics: canCheckBiometrics,
        availableBiometrics: biometrics,
      );
    } on PlatformException catch (e) {
      throw Exception(_friendlyMessage(e));
    } catch (e) {
      throw Exception(AppStrings.t('Cihaz biyometrik durumu alınamadı: $e'));
    }
  }

  Future<bool> authenticate({
    required String reason,
    bool persistAcrossBackgrounding = true,
  }) async {
    try {
      final status = await checkAvailability();
      if (!status.canUseBiometrics) {
        throw Exception(status.summaryLabel);
      }

      return await _localAuth.authenticate(
        localizedReason: AppStrings.t(reason),
        biometricOnly: true,
        sensitiveTransaction: true,
        persistAcrossBackgrounding: persistAcrossBackgrounding,
      );
    } on PlatformException catch (e) {
      throw Exception(_friendlyMessage(e));
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception(AppStrings.t('Biyometrik doğrulama tamamlanamadı: $e'));
    }
  }

  String _friendlyMessage(PlatformException error) {
    switch ((error.code).toLowerCase()) {
      case 'notavailable':
        return AppStrings.t('Bu cihazda biyometrik doğrulama kullanılamıyor.');
      case 'notenrolled':
        return AppStrings.t(
          'Önce cihaz ayarlarından parmak izi veya yüz doğrulama ekleyin.',
        );
      case 'passcodenotset':
        return AppStrings.t(
          'Biyometri için önce cihaz kilidi / ekran şifresi tanımlanmalı.',
        );
      case 'lockedout':
      case 'permanentlylockedout':
        return AppStrings.t(
          'Çok fazla hatalı deneme yapıldı. Cihaz kilidini açıp tekrar deneyin.',
        );
      default:
        return AppStrings.t(
          error.message?.trim().isNotEmpty == true
              ? error.message!
              : 'Biyometrik doğrulama şu anda tamamlanamadı.',
        );
    }
  }
}
