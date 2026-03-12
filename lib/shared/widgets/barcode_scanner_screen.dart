import 'package:flutter/material.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
  );

  bool _isClosing = false;
  String? _lastCode;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleDetect(BarcodeCapture capture) async {
    if (_isClosing) return;

    String? code;
    for (final barcode in capture.barcodes) {
      final rawValue = barcode.rawValue?.trim();
      if (rawValue != null && rawValue.isNotEmpty) {
        code = rawValue;
        break;
      }
    }

    if (code == null) return;

    setState(() {
      _isClosing = true;
      _lastCode = code;
    });

    await _controller.stop();
    if (!mounted) return;
    Navigator.of(context).pop(code);
  }

  String _messageForError(MobileScannerException error) {
    switch (error.errorCode) {
      case MobileScannerErrorCode.permissionDenied:
        return AppStrings.t(
          'Kamera izni kapalı. Ayarlar > Gizlilik > Kamera içinden izin verip tekrar deneyin.',
        );
      case MobileScannerErrorCode.unsupported:
        return AppStrings.t(
          'Bu cihazda canlı kamera kullanılamıyor. iOS simülatörü kullanıyorsanız fiziksel cihazda deneyin.',
        );
      default:
        return AppStrings.t(
          error.errorDetails?.message ??
              'Kamera başlatılamadı. Uygulamayı yeniden açıp tekrar deneyin.',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: MobileScanner(
              controller: _controller,
              fit: BoxFit.cover,
              tapToFocus: true,
              onDetect: _handleDetect,
              errorBuilder: (context, error) {
                return _ScannerErrorView(
                  title: AppStrings.t('Kamera hazır değil'),
                  message: _messageForError(error),
                );
              },
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.68),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.18),
                      Colors.black.withValues(alpha: 0.82),
                    ],
                    stops: const [0.0, 0.2, 0.58, 1.0],
                  ),
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(child: Center(child: _ScanWindowFrame())),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                children: [
                  Row(
                    children: [
                      _ScannerChromeButton(
                        icon: Icons.close_rounded,
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const Spacer(),
                      _SwitchCameraButton(controller: _controller),
                      const SizedBox(width: 10),
                      _TorchButton(controller: _controller),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.58),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.title,
                          style: AppTextStyles.heading2.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.subtitle,
                          style: AppTextStyles.body.copyWith(
                            color: Colors.white.withValues(alpha: 0.8),
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.qr_code_scanner_rounded,
                                color: Colors.white.withValues(alpha: 0.74),
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _lastCode == null
                                      ? AppStrings.t(
                                          'Kodu çerçevenin içine hizalayın. Okuma tamamlanınca ekran otomatik kapanır.',
                                        )
                                      : AppStrings.t('Algılandı: $_lastCode'),
                                  style: AppTextStyles.caption.copyWith(
                                    color: Colors.white.withValues(alpha: 0.84),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isClosing)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.42),
                ),
                child: const Center(
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.4,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ScanWindowFrame extends StatelessWidget {
  const _ScanWindowFrame();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 270,
      height: 270,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.88),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary.withValues(alpha: 0.28),
            blurRadius: 36,
            spreadRadius: 6,
          ),
        ],
      ),
      child: Stack(
        children: [
          Align(
            alignment: Alignment.center,
            child: Container(
              width: 196,
              height: 2,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0x0010B981),
                    Color(0xFF10B981),
                    Color(0x0010B981),
                  ],
                ),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const Positioned(top: 14, left: 14, child: _FrameCorner()),
          const Positioned(
            top: 14,
            right: 14,
            child: RotatedBox(quarterTurns: 1, child: _FrameCorner()),
          ),
          const Positioned(
            bottom: 14,
            right: 14,
            child: RotatedBox(quarterTurns: 2, child: _FrameCorner()),
          ),
          const Positioned(
            bottom: 14,
            left: 14,
            child: RotatedBox(quarterTurns: 3, child: _FrameCorner()),
          ),
        ],
      ),
    );
  }
}

class _FrameCorner extends StatelessWidget {
  const _FrameCorner();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 28,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: AppColors.secondary.withValues(alpha: 0.94),
              width: 4,
            ),
            left: BorderSide(
              color: AppColors.secondary.withValues(alpha: 0.94),
              width: 4,
            ),
          ),
        ),
      ),
    );
  }
}

class _ScannerChromeButton extends StatelessWidget {
  const _ScannerChromeButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Icon(icon, color: Colors.white),
        ),
      ),
    );
  }
}

class _TorchButton extends StatelessWidget {
  const _TorchButton({required this.controller});

  final MobileScannerController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, state, child) {
        if (!state.isInitialized || !state.isRunning) {
          return const SizedBox.shrink();
        }

        final icon = switch (state.torchState) {
          TorchState.on => Icons.flash_on_rounded,
          TorchState.off => Icons.flash_off_rounded,
          TorchState.auto => Icons.flash_auto_rounded,
          TorchState.unavailable => Icons.no_flash_rounded,
        };

        return _ScannerChromeButton(
          icon: icon,
          onPressed: state.torchState == TorchState.unavailable
              ? () {}
              : () {
                  controller.toggleTorch();
                },
        );
      },
    );
  }
}

class _SwitchCameraButton extends StatelessWidget {
  const _SwitchCameraButton({required this.controller});

  final MobileScannerController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, state, child) {
        if (!state.isInitialized || !state.isRunning) {
          return const SizedBox.shrink();
        }

        final availableCameras = state.availableCameras;
        if (availableCameras != null && availableCameras < 2) {
          return const SizedBox.shrink();
        }

        final icon = switch (state.cameraDirection) {
          CameraFacing.front => Icons.camera_front_rounded,
          CameraFacing.back => Icons.camera_rear_rounded,
          CameraFacing.external => Icons.usb_rounded,
          CameraFacing.unknown => Icons.cameraswitch_rounded,
        };

        return _ScannerChromeButton(
          icon: icon,
          onPressed: () {
            controller.switchCamera();
          },
        );
      },
    );
  }
}

class _ScannerErrorView extends StatelessWidget {
  const _ScannerErrorView({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF111827),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.videocam_off_rounded,
                color: Colors.white,
                size: 34,
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.heading3.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  color: Colors.white.withValues(alpha: 0.8),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
