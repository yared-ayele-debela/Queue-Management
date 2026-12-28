import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/models/enums.dart';
import '../../data/models/staff_models.dart';
import 'auth_provider.dart';

class _ServiceDraft {
  _ServiceDraft({required this.name, required this.minutes});

  String name;
  int minutes;
}

class StaffOnboardingScreen extends ConsumerStatefulWidget {
  const StaffOnboardingScreen({super.key});

  @override
  ConsumerState<StaffOnboardingScreen> createState() =>
      _StaffOnboardingScreenState();
}

class _StaffOnboardingScreenState extends ConsumerState<StaffOnboardingScreen> {
  static const List<String> _stepLabels = [
    'Shop details',
    'Queues',
    'Services',
    'Ready',
  ];

  static const Map<ShopType, List<String>> _presetQueues = {
    ShopType.barbershop: ['Station 1', 'Station 2'],
    ShopType.clinic: ['Room 1', 'Room 2'],
    ShopType.government: ['Counter A', 'Counter B'],
    ShopType.restaurant: ['Main dining', 'Patio'],
    ShopType.other: ['Desk 1'],
  };

  static final Map<ShopType, List<({String name, int minutes})>>
      _presetServices = {
    ShopType.barbershop: [
      (name: 'Classic haircut', minutes: 30),
      (name: 'Beard trim', minutes: 15),
    ],
    ShopType.clinic: [
      (name: 'General consultation', minutes: 20),
      (name: 'Follow-up visit', minutes: 10),
    ],
    ShopType.government: [
      (name: 'Document renewal', minutes: 15),
      (name: 'General inquiry', minutes: 10),
    ],
    ShopType.restaurant: [
      (name: 'Table for 1–2', minutes: 20),
      (name: 'Table for 3–4', minutes: 30),
    ],
    ShopType.other: [
      (name: 'Standard service', minutes: 15),
    ],
  };

  final _step1FormKey = GlobalKey<FormState>();
  final _ownerNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _passwordConfirmCtrl = TextEditingController();
  final _shopNameCtrl = TextEditingController();
  final _shopSlugCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  int _step = 1;
  bool _slugTouched = false;
  ShopType _shopType = ShopType.barbershop;
  List<String> _queues = List<String>.from(_presetQueues[ShopType.barbershop]!);
  List<_ServiceDraft> _services = _presetServices[ShopType.barbershop]!
      .map((s) => _ServiceDraft(name: s.name, minutes: s.minutes))
      .toList();

  bool _submitting = false;
  String? _error;
  StaffShop? _createdShop;

  @override
  void dispose() {
    _ownerNameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _passwordConfirmCtrl.dispose();
    _shopNameCtrl.dispose();
    _shopSlugCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  String _slugify(String value) {
    return value
        .toLowerCase()
        .trim()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
  }

  void _onShopTypeChanged(ShopType next) {
    setState(() {
      _shopType = next;
      _queues = List<String>.from(_presetQueues[next] ?? const ['Desk 1']);
      _services =
          (_presetServices[next] ?? const [(name: 'Standard service', minutes: 15)])
              .map((s) => _ServiceDraft(name: s.name, minutes: s.minutes))
              .toList();
    });
  }

  void _handleStep1Next() {
    setState(() => _error = null);
    if (!(_step1FormKey.currentState?.validate() ?? false)) return;
    setState(() => _step = 2);
  }

  Future<void> _completeOnboarding() async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    final cleanedQueues = _queues
        .map((q) => q.trim())
        .where((q) => q.isNotEmpty)
        .map((name) => <String, dynamic>{'name': name})
        .toList();

    final cleanedServices = _services
        .where((s) => s.name.trim().isNotEmpty)
        .map(
          (s) => <String, dynamic>{
            'name': s.name.trim(),
            'avg_duration_minutes': s.minutes.clamp(1, 480),
          },
        )
        .toList();

    try {
      final user = await ref.read(authProvider.notifier).registerOwner(
            name: _ownerNameCtrl.text,
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
            passwordConfirmation: _passwordConfirmCtrl.text,
            shopName: _shopNameCtrl.text,
            shopSlug: _shopSlugCtrl.text,
            shopType: _shopType.value,
            timezone: 'UTC',
            address: _addressCtrl.text,
            queues: cleanedQueues,
            services: cleanedServices,
          );
      if (!mounted) return;
      setState(() {
        _createdShop = user.shop;
        _step = 4;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.firstValidationError ?? e.message;
        if (e.fieldErrors.containsKey('email') ||
            e.fieldErrors.containsKey('shop_slug') ||
            e.fieldErrors.containsKey('password')) {
          _step = 1;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not complete registration.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create a shop'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (_step > 1 && _step < 4) {
              setState(() => _step--);
            } else if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Consistent header progress bar
            ResponsiveCenter(
              maxWidth: 640,
              padding: const EdgeInsets.fromLTRB(
                AppSpace.x6,
                AppSpace.x2,
                AppSpace.x6,
                AppSpace.x3,
              ),
              child: StepProgress(
                currentStep: _step,
                totalSteps: 4,
                stepLabels: _stepLabels,
              ),
            ),

            // Scrollable step body
            Expanded(
              child: SingleChildScrollView(
                child: ResponsiveCenter(
                  maxWidth: 640,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.x6,
                    AppSpace.x2,
                    AppSpace.x6,
                    AppSpace.x6,
                  ),
                  child: AppCard(
                    padding: const EdgeInsets.all(AppSpace.x6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_error != null) ...[
                          StatusBanner(
                            tone: StatusBannerTone.error,
                            message: _error!,
                          ),
                          const SizedBox(height: AppSpace.x4),
                        ],
                        if (_step == 1) _buildStep1(),
                        if (_step == 2) _buildStep2(),
                        if (_step == 3) _buildStep3(),
                        if (_step == 4 && _createdShop != null)
                          _buildStep4(_createdShop!),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Fixed bottom primary action bar
            Container(
              decoration: BoxDecoration(
                color: t.surface,
                border: Border(top: BorderSide(color: t.border)),
              ),
              child: SafeArea(
                top: false,
                child: ResponsiveCenter(
                  maxWidth: 640,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.x6,
                    vertical: AppSpace.x4,
                  ),
                  child: _buildBottomBar(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    if (_step == 1) {
      return AppButton(
        label: 'Continue to queues',
        variant: AppButtonVariant.primary,
        expand: true,
        onPressed: _handleStep1Next,
      );
    }

    if (_step == 2) {
      return Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'Back',
              variant: AppButtonVariant.secondary,
              onPressed: () => setState(() => _step = 1),
            ),
          ),
          const SizedBox(width: AppSpace.x3),
          Expanded(
            flex: 2,
            child: AppButton(
              label: 'Continue to services',
              variant: AppButtonVariant.primary,
              onPressed: () => setState(() => _step = 3),
            ),
          ),
        ],
      );
    }

    if (_step == 3) {
      return Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'Back',
              variant: AppButtonVariant.secondary,
              onPressed: _submitting ? null : () => setState(() => _step = 2),
            ),
          ),
          const SizedBox(width: AppSpace.x3),
          Expanded(
            flex: 2,
            child: AppButton(
              label: _submitting ? 'Creating shop...' : 'Finish setup',
              variant: AppButtonVariant.primary,
              loading: _submitting,
              onPressed: _completeOnboarding,
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: AppButton(
            label: 'QR poster',
            variant: AppButtonVariant.secondary,
            onPressed: () => context.go('/staff/qr'),
          ),
        ),
        const SizedBox(width: AppSpace.x3),
        Expanded(
          flex: 2,
          child: AppButton(
            label: 'Go to dashboard',
            variant: AppButtonVariant.accent,
            onPressed: () => context.go('/staff/dashboard'),
          ),
        ),
      ],
    );
  }

  Widget _buildStep1() {
    final t = context.tokens;

    return Form(
      key: _step1FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Shop details', style: context.textStyles.headlineSmall),
          const SizedBox(height: AppSpace.x1),
          Text(
            'Set up your account and shop profile in a couple of minutes.',
            style: context.textStyles.bodyMedium?.copyWith(color: t.textMuted),
          ),
          const SizedBox(height: AppSpace.x5),
          AppTextField(
            controller: _ownerNameCtrl,
            label: 'Your name',
            hintText: 'Jordan Lee',
            prefixIcon: Icons.person_outline_rounded,
            textInputAction: TextInputAction.next,
            validator: (v) => (v ?? '').trim().length < 2
                ? 'Enter at least 2 characters.'
                : null,
          ),
          const SizedBox(height: AppSpace.x3),
          AppTextField(
            controller: _emailCtrl,
            label: 'Work email',
            hintText: 'you@yourshop.com',
            prefixIcon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: (v) =>
                (v ?? '').trim().contains('@') ? null : 'Enter a valid email.',
          ),
          const SizedBox(height: AppSpace.x3),
          AppTextField(
            controller: _passwordCtrl,
            label: 'Password',
            hintText: 'At least 8 characters',
            prefixIcon: Icons.lock_outline_rounded,
            obscureText: true,
            textInputAction: TextInputAction.next,
            validator: (v) => (v ?? '').length < 8
                ? 'Password must be at least 8 characters.'
                : null,
          ),
          const SizedBox(height: AppSpace.x3),
          AppTextField(
            controller: _passwordConfirmCtrl,
            label: 'Confirm password',
            prefixIcon: Icons.lock_reset_rounded,
            obscureText: true,
            textInputAction: TextInputAction.next,
            validator: (v) =>
                v != _passwordCtrl.text ? 'Passwords do not match.' : null,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.x5),
            child: Divider(height: 1, color: t.border),
          ),
          AppTextField(
            controller: _shopNameCtrl,
            label: 'Business name',
            hintText: 'Downtown Clinic',
            prefixIcon: Icons.storefront_outlined,
            textInputAction: TextInputAction.next,
            onChanged: (val) {
              if (!_slugTouched) {
                _shopSlugCtrl.text = _slugify(val);
              }
            },
            validator: (v) => (v ?? '').trim().length < 2
                ? 'Enter your business name.'
                : null,
          ),
          const SizedBox(height: AppSpace.x3),
          DropdownButtonFormField<ShopType>(
            initialValue: _shopType,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Business type',
              prefixIcon: Icon(shopTypeIcon(_shopType), size: 20),
            ),
            items: ShopType.values
                .map(
                  (type) => DropdownMenuItem<ShopType>(
                    value: type,
                    child: Text(type.label),
                  ),
                )
                .toList(),
            onChanged: (val) {
              if (val != null) _onShopTypeChanged(val);
            },
          ),
          const SizedBox(height: AppSpace.x3),
          AppTextField(
            controller: _shopSlugCtrl,
            label: 'QR check-in slug',
            hintText: 'downtown-clinic',
            prefixIcon: Icons.link_rounded,
            helperText:
                'Customers open /s/${_shopSlugCtrl.text.isEmpty ? 'your-shop' : _shopSlugCtrl.text}',
            onChanged: (_) {
              _slugTouched = true;
              setState(() {});
            },
          ),
          const SizedBox(height: AppSpace.x3),
          AppTextField(
            controller: _addressCtrl,
            label: 'Address (optional)',
            hintText: '123 Main St',
            prefixIcon: Icons.location_on_outlined,
          ),
          const SizedBox(height: AppSpace.x3),
          Align(
            alignment: Alignment.center,
            child: AppButton(
              label: 'Already have a shop? Sign in',
              variant: AppButtonVariant.text,
              compact: true,
              onPressed: () => context.go('/staff/login'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2() {
    final t = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Set up your queues', style: context.textStyles.headlineSmall),
        const SizedBox(height: AppSpace.x1),
        Text(
          'Add counters, rooms, stations, or desks that customers can join.',
          style: context.textStyles.bodyMedium?.copyWith(color: t.textMuted),
        ),
        const SizedBox(height: AppSpace.x5),
        for (var i = 0; i < _queues.length; i++) ...[
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  key: ValueKey('queue_${_queues.length}_$i'),
                  initialValue: _queues[i],
                  hintText: 'Queue ${i + 1}',
                  onChanged: (val) => _queues[i] = val,
                ),
              ),
              if (_queues.length > 1) ...[
                const SizedBox(width: AppSpace.x2),
                IconButton(
                  tooltip: 'Remove queue',
                  color: t.error,
                  onPressed: () => setState(() => _queues.removeAt(i)),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpace.x3),
        ],
        AppButton(
          label: 'Add another queue',
          icon: Icons.add_rounded,
          variant: AppButtonVariant.secondary,
          expand: true,
          onPressed: () =>
              setState(() => _queues.add('Queue ${_queues.length + 1}')),
        ),
      ],
    );
  }

  Widget _buildStep3() {
    final t = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Add your services', style: context.textStyles.headlineSmall),
        const SizedBox(height: AppSpace.x1),
        Text(
          'Average service time helps estimate how long customers will wait.',
          style: context.textStyles.bodyMedium?.copyWith(color: t.textMuted),
        ),
        const SizedBox(height: AppSpace.x5),
        for (var i = 0; i < _services.length; i++) ...[
          Row(
            children: [
              Expanded(
                flex: 3,
                child: AppTextField(
                  key: ValueKey('svc_name_${_services.length}_$i'),
                  initialValue: _services[i].name,
                  hintText: 'Service name',
                  onChanged: (val) => _services[i].name = val,
                ),
              ),
              const SizedBox(width: AppSpace.x2),
              SizedBox(
                width: 92,
                child: AppTextField(
                  key: ValueKey('svc_min_${_services.length}_$i'),
                  initialValue: '${_services[i].minutes}',
                  keyboardType: TextInputType.number,
                  tabular: true,
                  suffixText: 'm',
                  onChanged: (val) =>
                      _services[i].minutes = int.tryParse(val) ?? 15,
                ),
              ),
              if (_services.length > 1) ...[
                const SizedBox(width: AppSpace.x1),
                IconButton(
                  tooltip: 'Remove service',
                  color: t.error,
                  onPressed: () => setState(() => _services.removeAt(i)),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpace.x3),
        ],
        AppButton(
          label: 'Add another service',
          icon: Icons.add_rounded,
          variant: AppButtonVariant.secondary,
          expand: true,
          onPressed: () => setState(
            () => _services.add(_ServiceDraft(name: '', minutes: 15)),
          ),
        ),
      ],
    );
  }

  Widget _buildStep4(StaffShop shop) {
    final t = context.tokens;
    final joinUrl = '${AppConfig.publicWebBaseUrl}/s/${shop.slug}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const StatusPill(
          label: 'Shop ready',
          tone: StatusPillTone.success,
          icon: Icons.check_circle_outline_rounded,
        ),
        const SizedBox(height: AppSpace.x3),
        Text(
          '${shop.name} is live',
          textAlign: TextAlign.center,
          style: context.textStyles.headlineSmall,
        ),
        const SizedBox(height: AppSpace.x2),
        Text(
          "Print or share your QR poster and display today's code inside your shop.",
          textAlign: TextAlign.center,
          style: context.textStyles.bodyMedium?.copyWith(color: t.textMuted),
        ),
        const SizedBox(height: AppSpace.x5),
        Container(
          padding: const EdgeInsets.all(AppSpace.x4),
          decoration: BoxDecoration(
            color: t.posterPaper,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: t.posterBorder),
          ),
          child: Column(
            children: [
              QrImageView(
                data: joinUrl,
                size: 180,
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
              const SizedBox(height: AppSpace.x2),
              Text(
                '/s/${shop.slug}',
                style: context.textStyles.bodySmall?.copyWith(
                  color: t.posterMuted,
                  fontFeatures: AppTypography.tabular,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.x4),
        AppCard(
          tone: AppCardTone.accent,
          padding: const EdgeInsets.all(AppSpace.x5),
          child: Column(
            children: [
              Text(
                "Today's daily code",
                style: context.textStyles.bodySmall?.copyWith(
                  color: t.onAccent,
                  fontWeight: FontWeight.w700,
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
    );
  }
}
