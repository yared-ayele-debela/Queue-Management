import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/repositories/staff_repository.dart';
import '../staff_auth/auth_provider.dart';

class StaffQrPosterScreen extends ConsumerStatefulWidget {
  const StaffQrPosterScreen({super.key});

  @override
  ConsumerState<StaffQrPosterScreen> createState() =>
      _StaffQrPosterScreenState();
}

class _StaffQrPosterScreenState extends ConsumerState<StaffQrPosterScreen> {
  final _posterKey = GlobalKey();
  late final TextEditingController _baseUrlCtrl;
  bool _showDailyCode = true;
  bool _regenerating = false;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _baseUrlCtrl = TextEditingController(text: AppConfig.publicWebBaseUrl);
  }

  @override
  void dispose() {
    _baseUrlCtrl.dispose();
    super.dispose();
  }

  String _joinUrl(String slug) {
    final normalized = _baseUrlCtrl.text.trim().replaceAll(RegExp(r'/+$'), '');
    return '$normalized/s/$slug';
  }

  Future<void> _handleRegenerate() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Generate a new daily code?'),
        content: const Text(
          'The current code will stop working immediately for new check-ins.',
        ),
        actions: [
          AppButton(
            label: 'Cancel',
            compact: true,
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          AppButton(
            label: 'Generate code',
            compact: true,
            variant: AppButtonVariant.primary,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _regenerating = true);
    try {
      final updated =
          await ref.read(staffRepositoryProvider).regenerateDailyCode();
      ref.read(authProvider.notifier).setShop(updated);
      if (mounted) showAppSnackBar(context, 'Daily code updated.');
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _regenerating = false);
    }
  }

  Future<void> _sharePosterPng(String slug) async {
    setState(() => _sharing = true);
    try {
      final boundary = _posterKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final bytes = byteData.buffer.asUint8List();
      final xFile = XFile.fromData(
        bytes,
        mimeType: 'image/png',
        name: '$slug-queue-qr-poster.png',
      );
      await Share.shareXFiles(
        [xFile],
        text: 'Scan to join our queue: ${_joinUrl(slug)}',
      );
    } catch (_) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not export poster PNG on this platform.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shop = ref.watch(authProvider).shop;

    return Scaffold(
      appBar: AppBar(
        title: const Text('QR poster'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/staff/dashboard');
            }
          },
        ),
      ),
      body: shop == null
          ? const ResponsiveCenter(
              maxWidth: 640,
              child: CardLoadingSkeleton(lines: 4),
            )
          : SingleChildScrollView(
              child: ResponsiveCenter(
                maxWidth: 640,
                padding: const EdgeInsets.all(AppSpace.x5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Compact settings card above the large preview
                    AppCard(
                      padding: const EdgeInsets.all(AppSpace.x4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppTextField(
                            controller: _baseUrlCtrl,
                            label: 'Public base URL',
                            prefixIcon: Icons.link_rounded,
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: AppSpace.x2),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Show daily code on poster',
                              style: context.textStyles.bodyLarge,
                            ),
                            value: _showDailyCode,
                            onChanged: (v) =>
                                setState(() => _showDailyCode = v),
                          ),
                          const SizedBox(height: AppSpace.x2),
                          Wrap(
                            spacing: AppSpace.x2,
                            runSpacing: AppSpace.x2,
                            children: [
                              AppButton(
                                label: _sharing ? 'Preparing...' : 'Export PNG',
                                compact: true,
                                icon: Icons.download_rounded,
                                variant: AppButtonVariant.primary,
                                loading: _sharing,
                                onPressed: _sharing
                                    ? null
                                    : () => _sharePosterPng(shop.slug),
                              ),
                              AppButton(
                                label: 'Copy link',
                                compact: true,
                                icon: Icons.copy_rounded,
                                variant: AppButtonVariant.secondary,
                                onPressed: () {
                                  Clipboard.setData(
                                    ClipboardData(text: _joinUrl(shop.slug)),
                                  );
                                  showAppSnackBar(context, 'Check-in link copied.');
                                },
                              ),
                              AppButton(
                                label: _regenerating ? 'Updating...' : 'New code',
                                compact: true,
                                icon: Icons.refresh_rounded,
                                variant: AppButtonVariant.secondary,
                                loading: _regenerating,
                                onPressed:
                                    _regenerating ? null : _handleRegenerate,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: AppSpace.x5),

                    // Large poster preview — always light with black QR on white in both themes
                    RepaintBoundary(
                      key: _posterKey,
                      child: Container(
                        padding: const EdgeInsets.all(AppSpace.x6),
                        decoration: BoxDecoration(
                          color: t.posterPaper,
                          borderRadius: BorderRadius.circular(AppRadius.panel),
                          border: Border.all(color: t.posterBorder),
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpace.x4,
                                vertical: AppSpace.x2,
                              ),
                              decoration: BoxDecoration(
                                color: t.accent,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.pill),
                              ),
                              child: Text(
                                'Virtual Queue check-in',
                                style: context.textStyles.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: t.onAccent,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpace.x4),
                            Text(
                              shop.name,
                              textAlign: TextAlign.center,
                              style: context.textStyles.headlineSmall?.copyWith(
                                color: t.posterInk,
                              ),
                            ),
                            if (shop.address != null &&
                                shop.address!.isNotEmpty) ...[
                              const SizedBox(height: AppSpace.x1),
                              Text(
                                shop.address!,
                                textAlign: TextAlign.center,
                                style: context.textStyles.bodySmall?.copyWith(
                                  color: t.posterMuted,
                                ),
                              ),
                            ],
                            const SizedBox(height: AppSpace.x3),
                            Text(
                              'Scan to join the line from your phone',
                              textAlign: TextAlign.center,
                              style: context.textStyles.bodyLarge?.copyWith(
                                color: t.posterInk,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: AppSpace.x5),
                            Container(
                              padding: const EdgeInsets.all(AppSpace.x4),
                              decoration: BoxDecoration(
                                color: t.posterPaper,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.card),
                                border: Border.all(
                                  color: t.posterInk,
                                  width: 2,
                                ),
                              ),
                              child: QrImageView(
                                data: _joinUrl(shop.slug),
                                size: 240,
                                backgroundColor: t.posterPaper,
                                eyeStyle: QrEyeStyle(
                                  eyeShape: QrEyeShape.square,
                                  color: t.posterInk,
                                ),
                                dataModuleStyle: QrDataModuleStyle(
                                  dataModuleShape: QrDataModuleShape.square,
                                  color: t.posterInk,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpace.x3),
                            Text(
                              _joinUrl(shop.slug),
                              textAlign: TextAlign.center,
                              style: context.textStyles.bodySmall?.copyWith(
                                color: t.posterMuted,
                                fontFeatures: AppTypography.tabular,
                              ),
                            ),
                            if (_showDailyCode) ...[
                              const SizedBox(height: AppSpace.x5),
                              Container(
                                width: 280,
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpace.x4,
                                  horizontal: AppSpace.x5,
                                ),
                                decoration: BoxDecoration(
                                  color: t.accent,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.card),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      "Today's daily code",
                                      style: context.textStyles.bodySmall
                                          ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: t.onAccent,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpace.x1),
                                    Text(
                                      shop.dailyCode ?? '----',
                                      style: AppTypography.dailyCode(t.onAccent),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: AppSpace.x6),
                            Row(
                              children: [
                                Expanded(
                                  child: _PosterStep(
                                    title: '1. Scan QR',
                                    subtitle: 'Open with your camera.',
                                    ink: t.posterInk,
                                    muted: t.posterMuted,
                                    border: t.posterBorder,
                                  ),
                                ),
                                const SizedBox(width: AppSpace.x2),
                                Expanded(
                                  child: _PosterStep(
                                    title: '2. Enter code',
                                    subtitle: "Type today's code and info.",
                                    ink: t.posterInk,
                                    muted: t.posterMuted,
                                    border: t.posterBorder,
                                  ),
                                ),
                                const SizedBox(width: AppSpace.x2),
                                Expanded(
                                  child: _PosterStep(
                                    title: '3. Watch live',
                                    subtitle: 'Get alerted when called.',
                                    ink: t.posterInk,
                                    muted: t.posterMuted,
                                    border: t.posterBorder,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _PosterStep extends StatelessWidget {
  const _PosterStep({
    required this.title,
    required this.subtitle,
    required this.ink,
    required this.muted,
    required this.border,
  });

  final String title;
  final String subtitle;
  final Color ink;
  final Color muted;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.x3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpace.x4),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: context.textStyles.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          const SizedBox(height: AppSpace.x1),
          Text(
            subtitle,
            style: context.textStyles.bodySmall?.copyWith(
              color: muted,
            ),
          ),
        ],
      ),
    );
  }
}
