import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/qr_payload_parser.dart';
import '../../core/widgets/app_widgets.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _handledScan = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handledScan) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null || raw.isEmpty) continue;
      final slug = QrPayloadParser.extractShopSlug(raw);
      if (slug != null) {
        _handledScan = true;
        context.pushReplacement('/s/$slug');
        return;
      }
    }

    if (mounted) {
      showAppSnackBar(
        context,
        'Not a recognized Virtual Queue shop QR code.',
        isError: true,
      );
    }
  }

  Future<void> _showManualSlugDialog() async {
    final textController = TextEditingController();
    final slug = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enter shop code'),
        content: AppTextField(
          controller: textController,
          autofocus: true,
          label: 'Shop slug or check-in link',
          hintText: 'my-shop',
          onFieldSubmitted: (val) {
            final parsed = QrPayloadParser.extractShopSlug(val);
            if (parsed != null) Navigator.of(ctx).pop(parsed);
          },
        ),
        actions: [
          AppButton(
            label: 'Cancel',
            compact: true,
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          AppButton(
            label: 'Open shop',
            compact: true,
            variant: AppButtonVariant.primary,
            onPressed: () {
              final parsed =
                  QrPayloadParser.extractShopSlug(textController.text);
              if (parsed != null) Navigator.of(ctx).pop(parsed);
            },
          ),
        ],
      ),
    );
    textController.dispose();

    if (slug != null && mounted) {
      context.pushReplacement('/s/$slug');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Scaffold(
      backgroundColor: t.scannerBackdrop,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error, child) {
              return Center(
                child: ResponsiveCenter(
                  maxWidth: 420,
                  padding: const EdgeInsets.all(AppSpace.x6),
                  child: AppCard(
                    padding: const EdgeInsets.all(AppSpace.x6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.videocam_off_outlined,
                          size: 36,
                          color: t.textMuted,
                        ),
                        const SizedBox(height: AppSpace.x3),
                        Text(
                          'Camera unavailable',
                          style: context.textStyles.titleMedium,
                        ),
                        const SizedBox(height: AppSpace.x2),
                        Text(
                          error.errorDetails?.message ??
                              'Grant camera access or enter the shop code manually.',
                          textAlign: TextAlign.center,
                          style: context.textStyles.bodySmall,
                        ),
                        const SizedBox(height: AppSpace.x5),
                        AppButton(
                          label: 'Enter shop code',
                          variant: AppButtonVariant.primary,
                          expand: true,
                          onPressed: _showManualSlugDialog,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          // Viewfinder brackets
          IgnorePointer(
            child: Center(
              child: CustomPaint(
                size: const Size(248, 248),
                painter: _ScannerBracketPainter(color: t.accent),
              ),
            ),
          ),

          // Top bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.x4,
                  vertical: AppSpace.x3,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _ScannerCircleButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/');
                        }
                      },
                    ),
                    Flexible(
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: AppSpace.x2,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.x4,
                          vertical: AppSpace.x2,
                        ),
                        decoration: BoxDecoration(
                          color: t.scannerOverlay,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          'Scan QR code',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textStyles.labelLarge?.copyWith(
                            color: t.scannerForeground,
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        _ScannerCircleButton(
                          icon: _torchOn
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                          tooltip: 'Flashlight',
                          onPressed: () async {
                            await _controller.toggleTorch();
                            if (mounted) setState(() => _torchOn = !_torchOn);
                          },
                        ),
                        const SizedBox(width: AppSpace.x2),
                        _ScannerCircleButton(
                          icon: Icons.cameraswitch_outlined,
                          tooltip: 'Switch camera',
                          onPressed: () => _controller.switchCamera(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom hint + manual entry
          Positioned(
            left: AppSpace.x5,
            right: AppSpace.x5,
            bottom: AppSpace.x8,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.x4,
                    vertical: AppSpace.x2,
                  ),
                  decoration: BoxDecoration(
                    color: t.scannerOverlay,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    'Point your camera at the shop QR poster',
                    textAlign: TextAlign.center,
                    style: context.textStyles.bodySmall?.copyWith(
                      color: t.scannerForeground,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.x3),
                AppButton(
                  label: 'Enter shop code instead',
                  icon: Icons.keyboard_alt_outlined,
                  variant: AppButtonVariant.accent,
                  onPressed: _showManualSlugDialog,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerCircleButton extends StatelessWidget {
  const _ScannerCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: t.scannerOverlay,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        color: t.scannerForeground,
        icon: Icon(icon, size: 22),
        onPressed: onPressed,
      ),
    );
  }
}

class _ScannerBracketPainter extends CustomPainter {
  _ScannerBracketPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const len = 32.0;
    const r = 20.0;
    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(0, len)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(len, 0)
      ..moveTo(w - len, 0)
      ..lineTo(w - r, 0)
      ..quadraticBezierTo(w, 0, w, r)
      ..lineTo(w, len)
      ..moveTo(w, h - len)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(w - len, h)
      ..moveTo(len, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..lineTo(0, h - len);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ScannerBracketPainter old) =>
      old.color != color;
}
