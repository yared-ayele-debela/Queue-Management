import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/storage/app_storage.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/qr_payload_parser.dart';
import '../../core/widgets/app_widgets.dart';
import '../staff_auth/auth_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _slugController = TextEditingController();
  ({String ticketUuid, String? shopSlug})? _recentTicket;
  String? _slugError;

  @override
  void initState() {
    super.initState();
    _loadRecentTicket();
  }

  @override
  void dispose() {
    _slugController.dispose();
    super.dispose();
  }

  Future<void> _loadRecentTicket() async {
    final recent = await ref.read(appStorageProvider).getRecentActiveTicket();
    if (mounted) {
      setState(() => _recentTicket = recent);
    }
  }

  void _openEnteredSlug() {
    final slug = QrPayloadParser.extractShopSlug(_slugController.text);
    if (slug == null) {
      setState(
        () => _slugError = 'Enter a valid shop name, slug, or check-in link.',
      );
      return;
    }
    setState(() => _slugError = null);
    context.push('/s/$slug');
  }

  void _openDebugSheet() {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) {
        final t = ctx.tokens;
        return Padding(
          padding: const EdgeInsets.all(AppSpace.x6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Debug tools', style: ctx.textStyles.titleMedium),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.x3),
              AppCard(
                tone: AppCardTone.secondary,
                padding: const EdgeInsets.all(AppSpace.x4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'API: ${AppConfig.apiBaseUrl}',
                      style: ctx.textStyles.bodySmall?.copyWith(
                        color: t.textPrimary,
                        fontFeatures: AppTypography.tabular,
                      ),
                    ),
                    const SizedBox(height: AppSpace.x1),
                    Text(
                      'Reverb: ${AppConfig.reverbHost}:${AppConfig.reverbPort}',
                      style: ctx.textStyles.bodySmall?.copyWith(
                        fontFeatures: AppTypography.tabular,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.x4),
              AppButton(
                label: 'Open demo shop',
                icon: Icons.storefront_outlined,
                variant: AppButtonVariant.secondary,
                expand: true,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  context.push('/s/classic-cuts');
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final auth = ref.watch(authProvider);

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Golden header with rounded bottom corners and single primary action
            Container(
              decoration: BoxDecoration(
                color: t.accent,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(AppRadius.panel),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: ResponsiveCenter(
                  maxWidth: 640,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.x6,
                    AppSpace.x6,
                    AppSpace.x6,
                    AppSpace.x8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              'assets/images/icon-dark.png',
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                              semanticLabel: 'Virtual Queue logo',
                              errorBuilder: (_, __, ___) => Container(
                                width: 44,
                                height: 44,
                                color: t.onAccent,
                                child: Icon(
                                  Icons.confirmation_number_outlined,
                                  color: t.accent,
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpace.x3),
                          Expanded(
                            child: Text(
                              'Virtual Queue',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textStyles.titleMedium?.copyWith(
                                color: t.onAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.x6),
                      Text(
                        'Join a line from your phone',
                        style: context.textStyles.headlineSmall?.copyWith(
                          color: t.onAccent,
                        ),
                      ),
                      const SizedBox(height: AppSpace.x2),
                      Text(
                        'Scan the QR code inside the shop to hold your spot and see live wait updates.',
                        style: context.textStyles.bodyMedium?.copyWith(
                          color: t.onAccent.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: AppSpace.x6),
                      AppButton(
                        label: 'Scan QR code',
                        icon: Icons.qr_code_scanner_rounded,
                        variant: AppButtonVariant.primary,
                        onAccent: true,
                        expand: true,
                        onPressed: () => context.push('/scan'),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Lower content
            ResponsiveCenter(
              maxWidth: 640,
              padding: const EdgeInsets.all(AppSpace.x6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_recentTicket != null) ...[
                    StatusBanner(
                      tone: StatusBannerTone.success,
                      title: 'You have an active ticket',
                      message: _recentTicket!.shopSlug != null
                          ? 'Return to your live spot at ${_recentTicket!.shopSlug}.'
                          : 'Return to your live ticket status.',
                      onDismiss: () async {
                        await ref
                            .read(appStorageProvider)
                            .clearRecentActiveTicket();
                        if (mounted) setState(() => _recentTicket = null);
                      },
                      action: AppButton(
                        label: 'View ticket',
                        compact: true,
                        variant: AppButtonVariant.primary,
                        onPressed: () =>
                            context.push('/t/${_recentTicket!.ticketUuid}'),
                      ),
                    ),
                    const SizedBox(height: AppSpace.x5),
                  ],

                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Or enter a shop code',
                          style: context.textStyles.titleMedium,
                        ),
                        const SizedBox(height: AppSpace.x1),
                        Text(
                          'Type the shop slug or paste a check-in link.',
                          style: context.textStyles.bodySmall,
                        ),
                        const SizedBox(height: AppSpace.x4),
                        AppTextField(
                          controller: _slugController,
                          label: 'Shop name or slug',
                          hintText: 'my-shop',
                          prefixIcon: Icons.storefront_outlined,
                          textInputAction: TextInputAction.go,
                          errorText: _slugError,
                          onFieldSubmitted: (_) => _openEnteredSlug(),
                        ),
                        const SizedBox(height: AppSpace.x3),
                        AppButton(
                          label: 'Open shop',
                          variant: AppButtonVariant.secondary,
                          expand: true,
                          onPressed: _openEnteredSlug,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpace.x6),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: AppSpace.x4,
                    runSpacing: AppSpace.x2,
                    children: [
                      AppButton(
                        label: auth.isAuthenticated
                            ? 'Open dashboard'
                            : 'Staff sign in',
                        variant: AppButtonVariant.text,
                        onPressed: () => context.push(
                          auth.isAuthenticated
                              ? '/staff/dashboard'
                              : '/staff/login',
                        ),
                      ),
                      AppButton(
                        label: 'Create a shop',
                        variant: AppButtonVariant.text,
                        onPressed: () => context.push('/staff/register'),
                      ),
                    ],
                  ),

                  if (kDebugMode) ...[
                    const SizedBox(height: AppSpace.x4),
                    Center(
                      child: AppButton(
                        label: 'Debug tools',
                        compact: true,
                        variant: AppButtonVariant.text,
                        icon: Icons.bug_report_outlined,
                        onPressed: _openDebugSheet,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
