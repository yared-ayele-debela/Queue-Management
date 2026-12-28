import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/realtime/reverb_client.dart';
import '../../core/services/alert_service.dart';
import '../../core/storage/app_storage.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/models/enums.dart';
import '../../data/models/public_ticket.dart';
import '../../data/repositories/public_repository.dart';

class _ActiveAlertBannerData {
  const _ActiveAlertBannerData({
    required this.level,
    required this.title,
    required this.body,
  });

  final TurnAlertLevel level;
  final String title;
  final String body;
}

class TicketStatusScreen extends ConsumerStatefulWidget {
  const TicketStatusScreen({super.key, required this.ticketUuid});

  final String ticketUuid;

  @override
  ConsumerState<TicketStatusScreen> createState() => _TicketStatusScreenState();
}

class _TicketStatusScreenState extends ConsumerState<TicketStatusScreen> {
  static const Duration _fallbackPollInterval = Duration(seconds: 10);

  PublicTicket? _ticket;
  bool _loading = true;
  bool _refreshing = false;
  bool _cancelling = false;
  bool _wsConnected = false;
  bool _soundEnabled = true;
  String? _error;
  _ActiveAlertBannerData? _activeAlert;
  TurnAlertLevel? _lastAlertLevel;

  ReverbClient? _reverbClient;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _initPreferencesAndLoad();
  }

  @override
  void dispose() {
    _teardownRealtime(fromDispose: true);
    super.dispose();
  }

  Future<void> _initPreferencesAndLoad() async {
    final sound = await ref.read(appStorageProvider).getSoundAlertsEnabled();
    await ref.read(alertServiceProvider).initialize();
    if (!mounted) return;
    setState(() => _soundEnabled = sound);
    await _loadTicket();
  }

  Future<void> _loadTicket({bool silent = false}) async {
    if (!silent) {
      setState(() => _refreshing = true);
    }

    try {
      final ticket = await ref
          .read(publicRepositoryProvider)
          .fetchTicket(widget.ticketUuid);
      if (!mounted) return;
      await _applyTicket(ticket);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.isNotFound ? 'Ticket not found.' : e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load ticket status.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _refreshing = false;
        });
      }
    }
  }

  Future<void> _applyTicket(PublicTicket ticket) async {
    setState(() {
      _ticket = ticket;
      _error = null;
    });

    if (!ticket.isActive) {
      _teardownRealtime();
      if (ticket.shop?.slug != null) {
        await ref
            .read(appStorageProvider)
            .clearShopTicketUuid(ticket.shop!.slug);
      }
    } else {
      _ensureRealtimeStarted();
    }

    _evaluateTurnAlerts(ticket);
  }

  void _ensureRealtimeStarted() {
    if (_reverbClient == null) {
      final client = ref.read(reverbFactoryProvider).createTicketClient(
            ticketUuid: widget.ticketUuid,
            onTicketUpdated: (payload) {
              final rawTicket = payload['ticket'];
              if (rawTicket is Map && _ticket != null && mounted) {
                final updated = _ticket!.mergeRealtime(
                  Map<String, dynamic>.from(rawTicket),
                );
                _applyTicket(updated);
              }
            },
            onConnectionChanged: (connected) {
              if (mounted) setState(() => _wsConnected = connected);
            },
          );
      _reverbClient = client;
      client.connect();
    }

    _pollTimer ??= Timer.periodic(_fallbackPollInterval, (_) {
      _loadTicket(silent: true);
    });
  }

  void _teardownRealtime({bool fromDispose = false}) {
    _pollTimer?.cancel();
    _pollTimer = null;
    _reverbClient?.dispose();
    _reverbClient = null;
    if (!fromDispose && mounted && _wsConnected) {
      setState(() => _wsConnected = false);
    } else {
      _wsConnected = false;
    }
  }

  void _evaluateTurnAlerts(PublicTicket ticket) {
    final notifyBefore = ticket.shop?.notifyBeforeCount ?? 1;
    TurnAlertLevel? level;

    if (ticket.status == TicketStatus.called) {
      level = TurnAlertLevel.called;
    } else if (ticket.status == TicketStatus.waiting &&
        ticket.waitingAhead != null &&
        ticket.waitingAhead! <= notifyBefore) {
      level = TurnAlertLevel.near;
    }

    if (level == null) {
      _lastAlertLevel = null;
      if (_activeAlert != null) {
        setState(() => _activeAlert = null);
      }
      return;
    }

    if (_lastAlertLevel != level) {
      _lastAlertLevel = level;
      final queueName = ticket.queue?.name ?? 'the counter';
      final ahead = ticket.waitingAhead ?? 0;

      final title = level == TurnAlertLevel.called
          ? "It's your turn!"
          : ahead == 0
              ? "You're next in line!"
              : 'Your turn is coming up soon!';

      final body = level == TurnAlertLevel.called
          ? 'Please head to $queueName right away.'
          : '${ahead == 0 ? 'Get ready — you are next.' : '$ahead ${ahead == 1 ? 'person' : 'people'} ahead of you.'} Stay near $queueName.';

      setState(() {
        _activeAlert = _ActiveAlertBannerData(
          level: level!,
          title: title,
          body: body,
        );
      });

      ref.read(alertServiceProvider).notifyTurn(
            level: level,
            title: title,
            body: body,
            soundEnabled: _soundEnabled,
          );
    }
  }

  Future<void> _confirmAndCancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave queue?'),
        content: const Text(
          'Are you sure you want to leave the queue? You will lose your spot.',
        ),
        actions: [
          AppButton(
            label: 'Keep spot',
            compact: true,
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          AppButton(
            label: 'Yes, leave',
            compact: true,
            variant: AppButtonVariant.destructive,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _cancelling = true;
      _error = null;
    });

    try {
      final deviceToken =
          await ref.read(appStorageProvider).getOrCreateDeviceToken();
      final updated = await ref
          .read(publicRepositoryProvider)
          .cancelTicket(widget.ticketUuid, deviceToken: deviceToken);
      if (!mounted) return;
      await _applyTicket(updated);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Unable to cancel ticket.');
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  Future<void> _toggleSound() async {
    final next = !_soundEnabled;
    setState(() => _soundEnabled = next);
    await ref.read(appStorageProvider).setSoundAlertsEnabled(next);
    if (next) {
      await ref.read(alertServiceProvider).playSound(TurnAlertLevel.near);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_ticket?.shop?.name ?? 'Your ticket'),
        leading: IconButton(
          tooltip: 'Home',
          icon: const Icon(Icons.home_outlined),
          onPressed: () => context.go('/'),
        ),
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    final t = context.tokens;

    if (_loading) {
      return const SingleChildScrollView(
        child: ResponsiveCenter(
          maxWidth: 640,
          padding: EdgeInsets.all(AppSpace.x5),
          child: CardLoadingSkeleton(lines: 4),
        ),
      );
    }

    final ticket = _ticket;
    if (ticket == null) {
      return ResponsiveCenter(
        maxWidth: 640,
        padding: const EdgeInsets.all(AppSpace.x6),
        child: EmptyState(
          icon: Icons.confirmation_number_outlined,
          title: 'Ticket unavailable',
          subtitle: _error ?? 'Ticket not found.',
          action: AppButton(
            label: 'Back to home',
            compact: true,
            variant: AppButtonVariant.primary,
            onPressed: () => context.go('/'),
          ),
        ),
      );
    }

    final isCalled = ticket.status == TicketStatus.called;

    return RefreshIndicator(
      onRefresh: () => _loadTicket(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ResponsiveCenter(
          maxWidth: 640,
          padding: const EdgeInsets.all(AppSpace.x5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_activeAlert != null) ...[
                StatusBanner(
                  tone: _activeAlert!.level == TurnAlertLevel.called
                      ? StatusBannerTone.success
                      : StatusBannerTone.warning,
                  title: _activeAlert!.title,
                  message: _activeAlert!.body,
                  onDismiss: () => setState(() => _activeAlert = null),
                ),
                const SizedBox(height: AppSpace.x4),
              ],

              AppCard(
                padding: const EdgeInsets.all(AppSpace.x6),
                radius: AppRadius.panel,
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
                              Text(
                                ticket.shop?.name ?? 'Shop',
                                style: context.textStyles.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: AppSpace.x1),
                              Text(
                                ticket.queue?.name ?? 'Queue',
                                style: context.textStyles.titleMedium,
                              ),
                            ],
                          ),
                        ),
                        StatusPill(
                          label: ticket.status.displayLabel,
                          tone: _statusPillTone(ticket.status),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.x5),

                    // Ticket number centerpiece
                    AppCard(
                      tone: isCalled ? AppCardTone.accent : AppCardTone.panel,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpace.x6,
                        horizontal: AppSpace.x5,
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Your ticket number',
                            style: context.textStyles.bodySmall?.copyWith(
                              color: isCalled
                                  ? t.onAccent.withValues(alpha: 0.8)
                                  : t.onPanelMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpace.x2),
                          Text(
                            '#${ticket.ticketNumber}',
                            style: TextStyle(
                              fontFamily: AppTypography.fontFamily,
                              fontSize: 56,
                              fontWeight: FontWeight.w800,
                              height: 1.0,
                              fontFeatures: AppTypography.tabular,
                              color: isCalled ? t.onAccent : t.onPanel,
                            ),
                          ),
                          const SizedBox(height: AppSpace.x2),
                          Text(
                            ticket.service != null
                                ? '${ticket.customerName} · ${ticket.service!.name}'
                                : ticket.customerName,
                            textAlign: TextAlign.center,
                            style: context.textStyles.bodyLarge?.copyWith(
                              color: isCalled
                                  ? t.onAccent
                                  : t.onPanel.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (isCalled) ...[
                      const SizedBox(height: AppSpace.x4),
                      StatusBanner(
                        tone: StatusBannerTone.success,
                        title:
                            'Please head to ${ticket.queue?.name ?? 'the counter'} now!',
                        message: ticket.shop?.noShowMinutes != null
                            ? 'Your spot is held for ${ticket.shop!.noShowMinutes} minutes.'
                            : 'Staff are ready to serve you.',
                      ),
                    ],

                    if (ticket.status == TicketStatus.waiting) ...[
                      const SizedBox(height: AppSpace.x4),
                      Row(
                        children: [
                          Expanded(
                            child: AppCard(
                              tone: AppCardTone.secondary,
                              padding: const EdgeInsets.all(AppSpace.x4),
                              child: Column(
                                children: [
                                  Text(
                                    'Position',
                                    style: context.textStyles.bodySmall,
                                  ),
                                  const SizedBox(height: AppSpace.x1),
                                  Text(
                                    '#${ticket.position ?? '-'}',
                                    style: context.textStyles.headlineSmall
                                        ?.copyWith(
                                      fontFeatures: AppTypography.tabular,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpace.x1),
                                  Text(
                                    (ticket.waitingAhead ?? 0) == 0
                                        ? "You're next!"
                                        : '${ticket.waitingAhead} ahead of you',
                                    style: context.textStyles.bodySmall
                                        ?.copyWith(
                                      fontFeatures: AppTypography.tabular,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpace.x3),
                          Expanded(
                            child: AppCard(
                              tone: AppCardTone.secondary,
                              padding: const EdgeInsets.all(AppSpace.x4),
                              child: Column(
                                children: [
                                  Text(
                                    'Estimated wait',
                                    style: context.textStyles.bodySmall,
                                  ),
                                  const SizedBox(height: AppSpace.x1),
                                  Text(
                                    (ticket.estimatedWaitMinutes ?? 0) == 0
                                        ? '<5 min'
                                        : '~${ticket.estimatedWaitMinutes} min',
                                    style: context.textStyles.headlineSmall
                                        ?.copyWith(
                                      fontFeatures: AppTypography.tabular,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpace.x1),
                                  Text(
                                    'Live estimate',
                                    style: context.textStyles.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    if (_error != null) ...[
                      const SizedBox(height: AppSpace.x4),
                      StatusBanner(
                        tone: StatusBannerTone.error,
                        message: _error!,
                      ),
                    ],

                    const SizedBox(height: AppSpace.x5),

                    if (ticket.isActive)
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: _refreshing ? 'Refreshing...' : 'Refresh',
                              compact: true,
                              icon: Icons.refresh_rounded,
                              variant: AppButtonVariant.secondary,
                              loading: _refreshing,
                              onPressed:
                                  _refreshing ? null : () => _loadTicket(),
                            ),
                          ),
                          const SizedBox(width: AppSpace.x3),
                          Expanded(
                            child: AppButton(
                              label: _soundEnabled ? 'Alerts on' : 'Alerts off',
                              compact: true,
                              icon: _soundEnabled
                                  ? Icons.notifications_active_outlined
                                  : Icons.notifications_off_outlined,
                              variant: _soundEnabled
                                  ? AppButtonVariant.accent
                                  : AppButtonVariant.secondary,
                              onPressed: _toggleSound,
                            ),
                          ),
                        ],
                      ),

                    if (ticket.canCancel) ...[
                      const SizedBox(height: AppSpace.x3),
                      AppButton(
                        label: _cancelling ? 'Cancelling...' : 'Leave queue',
                        variant: AppButtonVariant.destructive,
                        expand: true,
                        loading: _cancelling,
                        onPressed: _cancelling ? null : _confirmAndCancel,
                      ),
                    ],

                    if (!ticket.isActive && ticket.shop?.slug != null) ...[
                      AppButton(
                        label: 'Join ${ticket.shop!.name} again',
                        variant: AppButtonVariant.primary,
                        expand: true,
                        onPressed: () => context.go('/s/${ticket.shop!.slug}'),
                      ),
                    ],

                    if (ticket.isActive) ...[
                      const SizedBox(height: AppSpace.x4),
                      Center(
                        child: StatusPill(
                          label: _wsConnected
                              ? 'Live updates connected'
                              : 'Refreshing every 10 seconds',
                          tone: _wsConnected
                              ? StatusPillTone.success
                              : StatusPillTone.neutral,
                          showDot: true,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  StatusPillTone _statusPillTone(TicketStatus status) {
    switch (status) {
      case TicketStatus.waiting:
        return StatusPillTone.neutral;
      case TicketStatus.called:
        return StatusPillTone.warning;
      case TicketStatus.inService:
      case TicketStatus.done:
        return StatusPillTone.success;
      case TicketStatus.skipped:
        return StatusPillTone.warning;
      case TicketStatus.cancelled:
      case TicketStatus.noShow:
        return StatusPillTone.error;
    }
  }
}
