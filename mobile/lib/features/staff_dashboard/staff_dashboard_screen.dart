import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/realtime/reverb_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/models/enums.dart';
import '../../data/models/staff_models.dart';
import '../../data/repositories/staff_repository.dart';
import '../staff_auth/auth_provider.dart';
import 'widgets/manage_queues_tab.dart';
import 'widgets/manage_services_tab.dart';
import 'widgets/queue_board_card.dart';
import 'widgets/shop_settings_sheet.dart';
import 'widgets/walk_in_sheet.dart';

enum _DashboardTab { live, queues, services }

class StaffDashboardScreen extends ConsumerStatefulWidget {
  const StaffDashboardScreen({super.key});

  @override
  ConsumerState<StaffDashboardScreen> createState() =>
      _StaffDashboardScreenState();
}

class _StaffDashboardScreenState extends ConsumerState<StaffDashboardScreen> {
  static const Duration _pollInterval = Duration(seconds: 10);

  StaffShop? _shop;
  List<StaffQueue> _queues = const [];
  List<StaffService> _services = const [];
  bool _loading = true;
  String? _error;
  String? _busyKey;
  _DashboardTab _activeTab = _DashboardTab.live;
  bool _wsConnected = false;

  ReverbClient? _reverbClient;
  int? _subscribedShopId;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _shop = ref.read(authProvider).shop;
    _loadDashboard();
    _startPolling();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _reverbClient?.dispose();
    super.dispose();
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_pollInterval, (_) {
      if (_activeTab == _DashboardTab.live) {
        _loadDashboard(silent: true);
      }
    });
  }

  void _ensureReverbSubscription(int shopId) {
    if (_subscribedShopId == shopId && _reverbClient != null) return;
    _reverbClient?.dispose();
    _subscribedShopId = shopId;

    final client = ref.read(reverbFactoryProvider).createShopClient(
          shopId: shopId,
          onQueueUpdated: (_) {
            if (mounted) _loadDashboard(silent: true);
          },
          onConnectionChanged: (connected) {
            if (mounted) setState(() => _wsConnected = connected);
          },
        );
    _reverbClient = client;
    client.connect();
  }

  Future<void> _loadDashboard({bool silent = false}) async {
    if (!silent) {
      setState(() => _error = null);
    }

    try {
      final snapshot = await ref.read(staffRepositoryProvider).fetchDashboard();
      if (!mounted) return;
      ref.read(authProvider.notifier).setShop(snapshot.shop);
      setState(() {
        _shop = snapshot.shop;
        _queues = snapshot.queues;
        _services = snapshot.services;
        _loading = false;
      });
      _ensureReverbSubscription(snapshot.shop.id);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load dashboard. Check your connection and retry.';
        _loading = false;
      });
    }
  }

  Future<void> _runAction(String key, Future<void> Function() action) async {
    setState(() {
      _error = null;
      _busyKey = key;
    });
    try {
      await action();
      await _loadDashboard(silent: true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Action failed. Please try again.');
    } finally {
      if (mounted) setState(() => _busyKey = null);
    }
  }

  Future<void> _confirmAndRegenerateCode() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Generate a new daily code?'),
        content: const Text(
          'The current code will stop working immediately for new check-ins. Customers already in line keep their spot.',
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

    setState(() {
      _error = null;
      _busyKey = 'daily-code';
    });
    try {
      final updatedShop =
          await ref.read(staffRepositoryProvider).regenerateDailyCode();
      if (!mounted) return;
      ref.read(authProvider.notifier).setShop(updatedShop);
      setState(() => _shop = updatedShop);
      showAppSnackBar(context, 'Daily code updated.');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Failed to update daily code.');
    } finally {
      if (mounted) setState(() => _busyKey = null);
    }
  }

  Future<void> _openWalkInSheet() async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => WalkInSheet(queues: _queues, services: _services),
    );
    if (added == true) {
      await _loadDashboard(silent: true);
      if (mounted) showAppSnackBar(context, 'Walk-in added to the queue.');
    }
  }

  Future<void> _openSettingsSheet() async {
    final shop = _shop;
    if (shop == null) return;
    final updated = await showModalBottomSheet<StaffShop>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ShopSettingsSheet(shop: shop),
    );
    if (updated != null && mounted) {
      ref.read(authProvider.notifier).setShop(updated);
      setState(() => _shop = updated);
      showAppSnackBar(context, 'Shop settings saved.');
    }
  }

  Future<void> _handleLogout() async {
    await ref.read(authProvider.notifier).logout();
    if (mounted) context.go('/staff/login');
  }

  int? _actionQueueId() {
    for (final q in _queues) {
      if (q.calledTickets.isNotEmpty) return q.id;
    }
    for (final q in _queues) {
      if (q.waitingTickets.isNotEmpty) return q.id;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final auth = ref.watch(authProvider);
    final user = auth.user;
    final shop = _shop ?? auth.shop;
    final hasActiveQueues = _queues.any((q) => q.isActive);
    final canAddWalkIn = shop?.status == ShopStatus.active && hasActiveQueues;

    return Scaffold(
      floatingActionButton: canAddWalkIn
          ? FloatingActionButton.extended(
              backgroundColor: t.accent,
              foregroundColor: t.onAccent,
              elevation: 1,
              shape: const StadiumBorder(),
              onPressed: _openWalkInSheet,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text(
                'Add walk-in',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => _loadDashboard(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Golden header with rounded bottom corners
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
                    maxWidth: 1080,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.x5,
                      AppSpace.x4,
                      AppSpace.x5,
                      AppSpace.x6,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  StatusPill(
                                    label: _wsConnected ? 'Live' : 'Reconnecting',
                                    tone: StatusPillTone.onAccent,
                                    showDot: true,
                                  ),
                                  const SizedBox(height: AppSpace.x3),
                                  Text(
                                    shop?.name ?? 'Shop dashboard',
                                    style: context.textStyles.headlineSmall
                                        ?.copyWith(color: t.onAccent),
                                  ),
                                  if (user != null) ...[
                                    const SizedBox(height: AppSpace.x1),
                                    Text(
                                      '${user.name} · ${user.role.value}',
                                      style: context.textStyles.bodySmall
                                          ?.copyWith(
                                        color:
                                            t.onAccent.withValues(alpha: 0.78),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Refresh',
                                  color: t.onAccent,
                                  onPressed: () => _loadDashboard(),
                                  icon: const Icon(Icons.refresh_rounded),
                                ),
                                IconButton(
                                  tooltip: 'Shop settings',
                                  color: t.onAccent,
                                  onPressed:
                                      shop == null ? null : _openSettingsSheet,
                                  icon: const Icon(Icons.settings_outlined),
                                ),
                                IconButton(
                                  tooltip: 'Sign out',
                                  color: t.onAccent,
                                  onPressed: _handleLogout,
                                  icon: const Icon(Icons.logout_rounded),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Main scrollable dashboard body
              ResponsiveCenter(
                maxWidth: 1080,
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.x5,
                  AppSpace.x5,
                  AppSpace.x5,
                  104,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Daily code card (white surface, 42 bold tabular digits)
                    AppCard(
                      padding: const EdgeInsets.all(AppSpace.x5),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: AppSpace.x2,
                            children: [
                              Text(
                                'Daily check-in code',
                                style: context.textStyles.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (shop != null)
                                TextButton(
                                  onPressed: () =>
                                      context.push('/s/${shop.slug}'),
                                  child: Text(
                                    '/s/${shop.slug}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpace.x1),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Text(
                                  shop?.dailyCode ?? '----',
                                  style: AppTypography.dailyCode(t.textPrimary),
                                ),
                              ),
                              if (shop?.dailyCode != null)
                                IconButton(
                                  tooltip: 'Copy daily code',
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: shop!.dailyCode!),
                                    );
                                    showAppSnackBar(
                                      context,
                                      'Daily code copied.',
                                    );
                                  },
                                  icon: const Icon(Icons.copy_rounded),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpace.x4),
                          Wrap(
                            spacing: AppSpace.x2,
                            runSpacing: AppSpace.x2,
                            children: [
                              AppButton(
                                label: 'QR poster',
                                compact: true,
                                icon: Icons.qr_code_2_rounded,
                                variant: AppButtonVariant.primary,
                                onPressed: () => context.push('/staff/qr'),
                              ),
                              AppButton(
                                label: _busyKey == 'daily-code'
                                    ? 'Updating...'
                                    : 'New code',
                                compact: true,
                                icon: Icons.refresh_rounded,
                                variant: AppButtonVariant.secondary,
                                loading: _busyKey == 'daily-code',
                                onPressed: _busyKey == 'daily-code'
                                    ? null
                                    : _confirmAndRegenerateCode,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    if (shop != null && shop.status != ShopStatus.active) ...[
                      const SizedBox(height: AppSpace.x4),
                      const StatusBanner(
                        tone: StatusBannerTone.warning,
                        title: 'Shop check-ins paused',
                        message:
                            'New customers cannot join while the shop is inactive, but you can finish serving active tickets.',
                      ),
                    ],

                    if (!_wsConnected && !_loading && _error == null) ...[
                      const SizedBox(height: AppSpace.x4),
                      const StatusBanner(
                        tone: StatusBannerTone.offline,
                        message:
                            'Live connection interrupted. Refreshing automatically every 10 seconds.',
                      ),
                    ],

                    if (_error != null) ...[
                      const SizedBox(height: AppSpace.x4),
                      StatusBanner(
                        tone: StatusBannerTone.error,
                        message: _error!,
                        action: AppButton(
                          label: 'Try again',
                          compact: true,
                          variant: AppButtonVariant.secondary,
                          onPressed: () => _loadDashboard(),
                        ),
                      ),
                    ],

                    const SizedBox(height: AppSpace.x5),

                    // Pill tabs: Live, Queues, Services
                    PillTabs<_DashboardTab>(
                      selected: _activeTab,
                      onSelected: (tab) => setState(() => _activeTab = tab),
                      items: [
                        const PillTabItem(
                          value: _DashboardTab.live,
                          label: 'Live',
                        ),
                        PillTabItem(
                          value: _DashboardTab.queues,
                          label: 'Queues (${_queues.length})',
                        ),
                        PillTabItem(
                          value: _DashboardTab.services,
                          label: 'Services (${_services.length})',
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSpace.x5),

                    if (_loading)
                      const Column(
                        children: [
                          CardLoadingSkeleton(lines: 3),
                          SizedBox(height: AppSpace.x4),
                          CardLoadingSkeleton(lines: 3),
                        ],
                      )
                    else if (_activeTab == _DashboardTab.live)
                      _buildCharcoalQueuePanel(shop)
                    else if (_activeTab == _DashboardTab.queues)
                      ManageQueuesTab(
                        queues: _queues,
                        onChanged: () => _loadDashboard(silent: true),
                      )
                    else
                      ManageServicesTab(
                        services: _services,
                        onChanged: () => _loadDashboard(silent: true),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCharcoalQueuePanel(StaffShop? shop) {
    final t = context.tokens;

    return Container(
      padding: const EdgeInsets.all(AppSpace.x5),
      decoration: BoxDecoration(
        color: t.panelSurface,
        borderRadius: BorderRadius.circular(AppRadius.panel),
        border: Border.all(color: t.panelBorder),
      ),
      child: _queues.isEmpty
          ? EmptyState(
              onPanel: true,
              icon: Icons.view_agenda_outlined,
              title: 'No queues yet',
              subtitle:
                  'Create your first queue in the Queues tab so customers can check in.',
              action: AppButton(
                label: 'Go to queues',
                compact: true,
                variant: AppButtonVariant.accent,
                onPressed: () =>
                    setState(() => _activeTab = _DashboardTab.queues),
              ),
            )
          : _buildQueueGrid(shop),
    );
  }

  Widget _buildQueueGrid(StaffShop? shop) {
    final repo = ref.read(staffRepositoryProvider);
    final noShow = shop?.noShowMinutes ?? 5;
    final actionQueueId = _actionQueueId();

    return LayoutBuilder(
      builder: (context, constraints) {
        final twoCols = constraints.maxWidth >= 720;
        if (!twoCols) {
          return Column(
            children: [
              for (var i = 0; i < _queues.length; i++) ...[
                _buildBoardCard(
                  _queues[i],
                  noShow,
                  repo,
                  needsAction: _queues[i].id == actionQueueId,
                ),
                if (i < _queues.length - 1) const SizedBox(height: AppSpace.x4),
              ],
            ],
          );
        }

        final left = <Widget>[];
        final right = <Widget>[];
        for (var i = 0; i < _queues.length; i++) {
          final q = _queues[i];
          final card = Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.x4),
            child: _buildBoardCard(
              q,
              noShow,
              repo,
              needsAction: q.id == actionQueueId,
            ),
          );
          if (i.isEven) {
            left.add(card);
          } else {
            right.add(card);
          }
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Column(children: left)),
            const SizedBox(width: AppSpace.x4),
            Expanded(child: Column(children: right)),
          ],
        );
      },
    );
  }

  Widget _buildBoardCard(
    StaffQueue queue,
    int noShowMinutes,
    StaffRepository repo, {
    required bool needsAction,
  }) {
    return QueueBoardCard(
      queue: queue,
      noShowMinutes: noShowMinutes,
      busyKey: _busyKey,
      needsAction: needsAction,
      onCallNext: (qId) => _runAction('call-$qId', () => repo.callNext(qId)),
      onStart: (tId) => _runAction('start-$tId', () => repo.startTicket(tId)),
      onDone: (tId) => _runAction('done-$tId', () => repo.completeTicket(tId)),
      onSkip: (tId) => _runAction('skip-$tId', () => repo.skipTicket(tId)),
      onMoveBack: (tId, pos) => _runAction(
        'move-$tId',
        () => repo.moveBackTicket(tId, positions: pos),
      ),
      onRemove: (tId) => _runAction('remove-$tId', () => repo.removeTicket(tId)),
    );
  }
}
