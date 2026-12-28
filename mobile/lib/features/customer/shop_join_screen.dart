import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/services/location_service.dart';
import '../../core/storage/app_storage.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/models/enums.dart';
import '../../data/models/public_shop.dart';
import '../../data/repositories/public_repository.dart';

class ShopJoinScreen extends ConsumerStatefulWidget {
  const ShopJoinScreen({super.key, required this.slug});

  final String slug;

  @override
  ConsumerState<ShopJoinScreen> createState() => _ShopJoinScreenState();
}

class _ShopJoinScreenState extends ConsumerState<ShopJoinScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _partySizeController = TextEditingController(text: '1');
  final _dailyCodeController = TextEditingController();

  PublicShop? _shop;
  String? _deviceToken;
  int? _selectedQueueId;
  int? _selectedServiceId;
  GeoPoint? _coords;

  bool _loading = true;
  String? _loadError;
  bool _submitting = false;
  String? _formError;
  Map<String, List<String>> _fieldErrors = const {};

  @override
  void initState() {
    super.initState();
    _loadShop();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _partySizeController.dispose();
    _dailyCodeController.dispose();
    super.dispose();
  }

  Future<void> _loadShop() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      final storage = ref.read(appStorageProvider);
      final deviceToken = await storage.getOrCreateDeviceToken();
      final shop = await ref
          .read(publicRepositoryProvider)
          .fetchShop(widget.slug, deviceToken: deviceToken);

      if (!mounted) return;

      if (shop.activeTicketUuid != null && shop.activeTicketUuid!.isNotEmpty) {
        await storage.saveShopTicketUuid(widget.slug, shop.activeTicketUuid!);
        if (!mounted) return;
        context.go('/t/${shop.activeTicketUuid}');
        return;
      }

      await storage.clearShopTicketUuid(widget.slug);
      if (!mounted) return;

      setState(() {
        _deviceToken = deviceToken;
        _shop = shop;
        _selectedQueueId = shop.queues.isNotEmpty ? shop.queues.first.id : null;
        _selectedServiceId =
            shop.services.isNotEmpty ? shop.services.first.id : null;
        _loading = false;
      });

      if (shop.hasLocation) {
        ref.read(locationServiceProvider).getSoftCoordinates().then((pt) {
          if (mounted && pt != null) {
            setState(() => _coords = pt);
          }
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.isNotFound
            ? 'This shop could not be found. Check your QR code and try again.'
            : e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Unable to load shop details. Check your connection.';
        _loading = false;
      });
    }
  }

  Future<void> _handleSubmit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedQueueId == null || _deviceToken == null) return;

    setState(() {
      _submitting = true;
      _formError = null;
      _fieldErrors = const {};
    });

    try {
      final result = await ref.read(publicRepositoryProvider).joinQueue(
            slug: widget.slug,
            name: _nameController.text,
            phone: _phoneController.text,
            queueId: _selectedQueueId!,
            serviceId: _selectedServiceId,
            partySize: int.tryParse(_partySizeController.text.trim()) ?? 1,
            dailyCode: _dailyCodeController.text,
            deviceToken: _deviceToken!,
            lat: _coords?.lat,
            lng: _coords?.lng,
          );

      await ref
          .read(appStorageProvider)
          .saveShopTicketUuid(widget.slug, result.ticket.uuid);

      if (!mounted) return;
      context.go('/t/${result.ticket.uuid}');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _fieldErrors = e.fieldErrors;
        _formError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _formError = 'Could not join the queue. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  String? _fieldError(String key) {
    final errors = _fieldErrors[key];
    return (errors != null && errors.isNotEmpty) ? errors.first : null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_shop?.name ?? 'Check in'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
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
          child: Column(
            children: [
              CardLoadingSkeleton(lines: 2),
              SizedBox(height: AppSpace.x4),
              CardLoadingSkeleton(lines: 4),
            ],
          ),
        ),
      );
    }

    if (_loadError != null || _shop == null) {
      return ResponsiveCenter(
        maxWidth: 640,
        padding: const EdgeInsets.all(AppSpace.x6),
        child: EmptyState(
          icon: Icons.store_mall_directory_outlined,
          title: 'Shop unavailable',
          subtitle: _loadError ?? 'Shop not found.',
          action: AppButton(
            label: 'Try again',
            compact: true,
            variant: AppButtonVariant.primary,
            onPressed: _loadShop,
          ),
        ),
      );
    }

    final shop = _shop!;
    final canJoin = shop.acceptingTickets && shop.queues.isNotEmpty;

    return SingleChildScrollView(
      child: ResponsiveCenter(
        maxWidth: 640,
        padding: const EdgeInsets.all(AppSpace.x5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Shop header card
            AppCard(
              tone: AppCardTone.accent,
              padding: const EdgeInsets.all(AppSpace.x5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: t.onAccent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      shopTypeIcon(shop.type),
                      color: t.accent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppSpace.x4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: AppSpace.x2,
                          runSpacing: AppSpace.x1,
                          children: [
                            StatusPill(
                              label: shop.type.label,
                              tone: StatusPillTone.onAccent,
                            ),
                            if (shop.acceptingTickets)
                              const StatusPill(
                                label: 'Open',
                                tone: StatusPillTone.onAccent,
                                showDot: true,
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.x2),
                        Text(
                          shop.name,
                          style: context.textStyles.headlineSmall?.copyWith(
                            color: t.onAccent,
                          ),
                        ),
                        if (shop.address != null &&
                            shop.address!.isNotEmpty) ...[
                          const SizedBox(height: AppSpace.x1),
                          Text(
                            shop.address!,
                            style: context.textStyles.bodySmall?.copyWith(
                              color: t.onAccent.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpace.x4),

            if (!shop.acceptingTickets)
              const StatusBanner(
                tone: StatusBannerTone.warning,
                title: 'Not accepting new tickets right now',
                message: 'Please check with staff inside the shop.',
              )
            else if (shop.queues.isEmpty)
              const EmptyState(
                icon: Icons.view_agenda_outlined,
                title: 'No active queues available',
                subtitle: 'Check back shortly or ask staff for help.',
              )
            else
              AppCard(
                padding: const EdgeInsets.all(AppSpace.x5),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Join the queue', style: context.textStyles.titleMedium),
                      const SizedBox(height: AppSpace.x1),
                      Text(
                        'No account needed. Track your spot live on your phone.',
                        style: context.textStyles.bodySmall,
                      ),
                      if (_formError != null) ...[
                        const SizedBox(height: AppSpace.x4),
                        StatusBanner(
                          tone: StatusBannerTone.error,
                          message: _formError!,
                        ),
                      ],
                      const SizedBox(height: AppSpace.x5),
                      Text(
                        'Choose a queue',
                        style: context.textStyles.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpace.x3),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final itemWidth = constraints.maxWidth >= 400
                              ? (constraints.maxWidth - AppSpace.x3) / 2
                              : constraints.maxWidth;
                          return Wrap(
                            spacing: AppSpace.x3,
                            runSpacing: AppSpace.x3,
                            children: shop.queues.map((q) {
                              final selected = q.id == _selectedQueueId;
                              return SizedBox(
                                width: itemWidth,
                                child: AppCard(
                                  tone: selected
                                      ? AppCardTone.accent
                                      : AppCardTone.secondary,
                                  padding: const EdgeInsets.all(AppSpace.x4),
                                  borderColor: selected ? t.onAccent : t.border,
                                  borderWidth: selected ? 1.5 : 1,
                                  onTap: () =>
                                      setState(() => _selectedQueueId = q.id),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              q.name,
                                              style: context.textStyles.bodyLarge
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: selected
                                                    ? t.onAccent
                                                    : t.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: AppSpace.x1),
                                            Text(
                                              q.waitingCount == 0
                                                  ? 'No wait'
                                                  : '${q.waitingCount} waiting',
                                              style: context.textStyles.bodySmall
                                                  ?.copyWith(
                                                fontFeatures:
                                                    AppTypography.tabular,
                                                color: selected
                                                    ? t.onAccent
                                                        .withValues(alpha: 0.8)
                                                    : t.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        selected
                                            ? Icons.check_circle_rounded
                                            : Icons.radio_button_unchecked,
                                        color: selected
                                            ? t.onAccent
                                            : t.textMuted,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),
                      if (_fieldError('queue_id') != null) ...[
                        const SizedBox(height: AppSpace.x2),
                        Text(
                          _fieldError('queue_id')!,
                          style: context.textStyles.bodySmall?.copyWith(
                            color: t.error,
                          ),
                        ),
                      ],
                      if (shop.services.isNotEmpty) ...[
                        const SizedBox(height: AppSpace.x4),
                        DropdownButtonFormField<int>(
                          initialValue: _selectedServiceId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Service',
                            prefixIcon: const Icon(
                              Icons.work_outline_rounded,
                              size: 20,
                            ),
                            errorText: _fieldError('service_id'),
                          ),
                          items: shop.services
                              .map(
                                (svc) => DropdownMenuItem<int>(
                                  value: svc.id,
                                  child: Text(
                                    '${svc.name} (~${svc.avgDurationMinutes} min)',
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _selectedServiceId = val),
                        ),
                      ],
                      const SizedBox(height: AppSpace.x4),
                      AppTextField(
                        controller: _nameController,
                        label: 'Your name',
                        hintText: 'Alex Morgan',
                        prefixIcon: Icons.person_outline_rounded,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.name],
                        errorText: _fieldError('name'),
                        validator: (val) {
                          final trimmed = (val ?? '').trim();
                          if (trimmed.length < 2) {
                            return 'Enter at least 2 characters.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpace.x4),
                      AppTextField(
                        controller: _phoneController,
                        label: 'Phone number',
                        hintText: '+1 555 123 4567',
                        prefixIcon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        errorText: _fieldError('phone'),
                        validator: (val) {
                          final digits =
                              (val ?? '').replaceAll(RegExp(r'\D'), '');
                          if (digits.length < 7) {
                            return 'Enter a valid phone number.';
                          }
                          return null;
                        },
                      ),
                      if (shop.type == ShopType.restaurant) ...[
                        const SizedBox(height: AppSpace.x4),
                        AppTextField(
                          controller: _partySizeController,
                          label: 'Party size',
                          prefixIcon: Icons.groups_outlined,
                          keyboardType: TextInputType.number,
                          tabular: true,
                          textInputAction: TextInputAction.next,
                          errorText: _fieldError('party_size'),
                          validator: (val) {
                            final parsed = int.tryParse((val ?? '').trim());
                            if (parsed == null || parsed < 1 || parsed > 20) {
                              return 'Enter a party size between 1 and 20.';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: AppSpace.x4),
                      AppTextField(
                        controller: _dailyCodeController,
                        label: 'In-shop daily code',
                        hintText: '0000',
                        prefixIcon: Icons.pin_outlined,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _handleSubmit(),
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 22,
                          letterSpacing: 6,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTypography.tabular,
                          color: t.textPrimary,
                        ),
                        helperText:
                            'Shown on the counter or check-in sign inside ${shop.name}.',
                        errorText: _fieldError('daily_code'),
                        validator: (val) {
                          if ((val ?? '').trim().isEmpty) {
                            return 'Enter the daily code shown inside the shop.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpace.x6),
                      AppButton(
                        label: _submitting ? 'Joining queue...' : 'Join queue',
                        variant: AppButtonVariant.primary,
                        expand: true,
                        loading: _submitting,
                        onPressed:
                            (!canJoin || _submitting) ? null : _handleSubmit,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
