import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/services/location_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/staff_models.dart';
import '../../../data/repositories/staff_repository.dart';

/// Grouped, keyboard-safe shop settings bottom sheet with a fixed Save bar.
class ShopSettingsSheet extends ConsumerStatefulWidget {
  const ShopSettingsSheet({super.key, required this.shop});

  final StaffShop shop;

  @override
  ConsumerState<ShopSettingsSheet> createState() => _ShopSettingsSheetState();
}

class _ShopSettingsSheetState extends ConsumerState<ShopSettingsSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _noShowCtrl;
  late final TextEditingController _notifyBeforeCtrl;
  late ShopType _type;

  GeoPoint? _capturedCoords;
  bool _capturingLocation = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.shop.name);
    _addressCtrl = TextEditingController(text: widget.shop.address ?? '');
    _noShowCtrl = TextEditingController(text: '${widget.shop.noShowMinutes}');
    _notifyBeforeCtrl =
        TextEditingController(text: '${widget.shop.notifyBeforeCount}');
    _type = widget.shop.type;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _noShowCtrl.dispose();
    _notifyBeforeCtrl.dispose();
    super.dispose();
  }

  Future<void> _captureCurrentLocation() async {
    setState(() {
      _capturingLocation = true;
      _error = null;
    });
    final pt = await ref.read(locationServiceProvider).getSoftCoordinates();
    if (!mounted) return;
    setState(() {
      _capturingLocation = false;
      _capturedCoords = pt;
      if (pt == null) {
        _error = 'Could not capture GPS location. Check location permissions.';
      }
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final payload = <String, dynamic>{
      'name': _nameCtrl.text.trim(),
      'type': _type.value,
      'address': _addressCtrl.text.trim().isEmpty
          ? null
          : _addressCtrl.text.trim(),
      'no_show_minutes':
          (int.tryParse(_noShowCtrl.text.trim()) ?? 5).clamp(1, 60),
      'notify_before_count':
          (int.tryParse(_notifyBeforeCtrl.text.trim()) ?? 1).clamp(0, 20),
    };

    if (_capturedCoords != null) {
      payload['latitude'] = _capturedCoords!.lat;
      payload['longitude'] = _capturedCoords!.lng;
    }

    try {
      final updated =
          await ref.read(staffRepositoryProvider).updateShop(payload);
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.firstValidationError ?? e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Failed to update shop settings.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle + title bar
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.x3),
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: t.border,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.x6,
                AppSpace.x2,
                AppSpace.x3,
                AppSpace.x2,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Shop settings', style: context.textStyles.titleMedium),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: t.border),

            // Grouped scrollable sections
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpace.x6),
                child: Form(
                  key: _formKey,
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

                      // Group 1: Business details
                      Text(
                        'Business details',
                        style: context.textStyles.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpace.x2),
                      AppCard(
                        tone: AppCardTone.secondary,
                        padding: const EdgeInsets.all(AppSpace.x4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppTextField(
                              controller: _nameCtrl,
                              label: 'Shop name',
                              validator: (v) => (v ?? '').trim().length < 2
                                  ? 'Enter at least 2 characters.'
                                  : null,
                            ),
                            const SizedBox(height: AppSpace.x3),
                            DropdownButtonFormField<ShopType>(
                              initialValue: _type,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Business type',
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
                                if (val != null) setState(() => _type = val);
                              },
                            ),
                            const SizedBox(height: AppSpace.x3),
                            AppTextField(
                              controller: _addressCtrl,
                              label: 'Address',
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: AppSpace.x5),

                      // Group 2: Queue timing & alerts
                      Text(
                        'Queue timing and alerts',
                        style: context.textStyles.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpace.x2),
                      AppCard(
                        tone: AppCardTone.secondary,
                        padding: const EdgeInsets.all(AppSpace.x4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppTextField(
                              controller: _noShowCtrl,
                              keyboardType: TextInputType.number,
                              tabular: true,
                              label: 'No-show timeout (minutes)',
                              helperText:
                                  'Minutes to hold a spot after calling a customer before marking them as a no-show (1 to 60).',
                            ),
                            const SizedBox(height: AppSpace.x4),
                            AppTextField(
                              controller: _notifyBeforeCtrl,
                              keyboardType: TextInputType.number,
                              tabular: true,
                              label: 'Notify ahead count',
                              helperText:
                                  'Alert customers when this many people or fewer are ahead of them (0 notifies only the next person).',
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: AppSpace.x5),

                      // Group 3: Location
                      Text(
                        'Check-in location',
                        style: context.textStyles.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpace.x2),
                      AppCard(
                        tone: AppCardTone.secondary,
                        padding: const EdgeInsets.all(AppSpace.x4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Optionally save your shop coordinates to note whether customers check in nearby.',
                              style: context.textStyles.bodySmall,
                            ),
                            const SizedBox(height: AppSpace.x3),
                            AppButton(
                              label: _capturingLocation
                                  ? 'Getting location...'
                                  : _capturedCoords != null
                                      ? 'Location captured (${_capturedCoords!.lat}, ${_capturedCoords!.lng})'
                                      : 'Use current GPS location',
                              icon: Icons.my_location_outlined,
                              variant: AppButtonVariant.secondary,
                              loading: _capturingLocation,
                              expand: true,
                              onPressed: _capturingLocation
                                  ? null
                                  : _captureCurrentLocation,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Fixed Save bar
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.x6,
                AppSpace.x3,
                AppSpace.x6,
                AppSpace.x5,
              ),
              decoration: BoxDecoration(
                color: t.surface,
                border: Border(top: BorderSide(color: t.border)),
              ),
              child: AppButton(
                label: _saving ? 'Saving...' : 'Save changes',
                variant: AppButtonVariant.primary,
                loading: _saving,
                expand: true,
                onPressed: _saving ? null : _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
