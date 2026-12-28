import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../data/models/staff_models.dart';
import '../../../data/repositories/staff_repository.dart';

class ManageServicesTab extends ConsumerStatefulWidget {
  const ManageServicesTab({
    super.key,
    required this.services,
    required this.onChanged,
  });

  final List<StaffService> services;
  final Future<void> Function() onChanged;

  @override
  ConsumerState<ManageServicesTab> createState() => _ManageServicesTabState();
}

class _ManageServicesTabState extends ConsumerState<ManageServicesTab> {
  final _nameCtrl = TextEditingController();
  final _durationCtrl = TextEditingController(text: '20');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _durationCtrl.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() task) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await task();
      await widget.onChanged();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.firstValidationError ?? e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Operation failed. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleCreate() async {
    final name = _nameCtrl.text.trim();
    final mins = int.tryParse(_durationCtrl.text.trim()) ?? 20;
    if (name.isEmpty) return;
    await _run(() async {
      await ref.read(staffRepositoryProvider).createService(
            name: name,
            avgDurationMinutes: mins.clamp(1, 480),
          );
      _nameCtrl.clear();
      _durationCtrl.text = '20';
    });
  }

  Future<void> _editService(StaffService service) async {
    final nameCtrl = TextEditingController(text: service.name);
    final durCtrl = TextEditingController(text: '${service.avgDurationMinutes}');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit service'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(controller: nameCtrl, label: 'Service name'),
            const SizedBox(height: AppSpace.x3),
            AppTextField(
              controller: durCtrl,
              keyboardType: TextInputType.number,
              tabular: true,
              label: 'Average duration (minutes)',
            ),
          ],
        ),
        actions: [
          AppButton(
            label: 'Cancel',
            compact: true,
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          AppButton(
            label: 'Save',
            compact: true,
            variant: AppButtonVariant.primary,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );

    final nextName = nameCtrl.text.trim();
    final nextDur =
        int.tryParse(durCtrl.text.trim()) ?? service.avgDurationMinutes;
    nameCtrl.dispose();
    durCtrl.dispose();

    if (confirmed == true && nextName.isNotEmpty) {
      await _run(
        () => ref.read(staffRepositoryProvider).updateService(
              service.id,
              name: nextName,
              avgDurationMinutes: nextDur.clamp(1, 480),
            ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return AppCard(
      padding: const EdgeInsets.all(AppSpace.x5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Manage services', style: context.textStyles.titleMedium),
          const SizedBox(height: AppSpace.x1),
          Text(
            'Average service times are used to estimate customer wait times.',
            style: context.textStyles.bodySmall,
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.x3),
            StatusBanner(tone: StatusBannerTone.error, message: _error!),
          ],
          const SizedBox(height: AppSpace.x4),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: _nameCtrl,
                  hintText: 'Service name',
                ),
              ),
              const SizedBox(width: AppSpace.x2),
              SizedBox(
                width: 88,
                child: AppTextField(
                  controller: _durationCtrl,
                  keyboardType: TextInputType.number,
                  tabular: true,
                  suffixText: 'm',
                ),
              ),
              const SizedBox(width: AppSpace.x2),
              AppButton(
                label: 'Add',
                variant: AppButtonVariant.primary,
                loading: _busy,
                onPressed: _busy ? null : _handleCreate,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.x4),
          if (widget.services.isEmpty)
            const EmptyState(
              compact: true,
              title: 'No services added yet',
              subtitle: 'Add optional services to refine wait estimates.',
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: widget.services.length,
              separatorBuilder: (_, __) => Divider(height: 1, color: t.border),
              itemBuilder: (context, index) {
                final svc = widget.services[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.x3),
                  child: Wrap(
                    spacing: AppSpace.x2,
                    runSpacing: AppSpace.x2,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                svc.name,
                                style: context.textStyles.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: AppSpace.x2),
                              StatusPill(
                                label: svc.isActive ? 'Active' : 'Hidden',
                                tone: svc.isActive
                                    ? StatusPillTone.success
                                    : StatusPillTone.neutral,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpace.x1),
                          Text(
                            '~${svc.avgDurationMinutes} minutes',
                            style: context.textStyles.bodySmall?.copyWith(
                              fontFeatures: AppTypography.tabular,
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: AppSpace.x2,
                        runSpacing: AppSpace.x2,
                        children: [
                          AppButton(
                            label: 'Edit',
                            compact: true,
                            variant: AppButtonVariant.secondary,
                            onPressed: _busy ? null : () => _editService(svc),
                          ),
                          AppButton(
                            label: svc.isActive ? 'Hide' : 'Show',
                            compact: true,
                            variant: AppButtonVariant.secondary,
                            onPressed: _busy
                                ? null
                                : () => _run(
                                      () => ref
                                          .read(staffRepositoryProvider)
                                          .updateService(
                                            svc.id,
                                            isActive: !svc.isActive,
                                          ),
                                    ),
                          ),
                          AppButton(
                            label: 'Delete',
                            compact: true,
                            variant: AppButtonVariant.destructive,
                            onPressed: _busy
                                ? null
                                : () => _run(
                                      () => ref
                                          .read(staffRepositoryProvider)
                                          .deleteService(svc.id),
                                    ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
