import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../data/models/staff_models.dart';
import '../../../data/repositories/staff_repository.dart';

class ManageQueuesTab extends ConsumerStatefulWidget {
  const ManageQueuesTab({
    super.key,
    required this.queues,
    required this.onChanged,
  });

  final List<StaffQueue> queues;
  final Future<void> Function() onChanged;

  @override
  ConsumerState<ManageQueuesTab> createState() => _ManageQueuesTabState();
}

class _ManageQueuesTabState extends ConsumerState<ManageQueuesTab> {
  final _newNameCtrl = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _newNameCtrl.dispose();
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

  Future<void> _renameQueue(StaffQueue queue) async {
    final ctrl = TextEditingController(text: queue.name);
    final updatedName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename queue'),
        content: AppTextField(
          controller: ctrl,
          autofocus: true,
          label: 'Queue name',
        ),
        actions: [
          AppButton(
            label: 'Cancel',
            compact: true,
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          AppButton(
            label: 'Save',
            compact: true,
            variant: AppButtonVariant.primary,
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (updatedName != null && updatedName.isNotEmpty) {
      await _run(
        () => ref
            .read(staffRepositoryProvider)
            .updateQueue(queue.id, name: updatedName),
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
          Text('Manage queues', style: context.textStyles.titleMedium),
          const SizedBox(height: AppSpace.x1),
          Text(
            'Add stations, counters, rooms, or desks, or pause them when unavailable.',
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
                  controller: _newNameCtrl,
                  hintText: 'Counter B or Room 2',
                  onFieldSubmitted: (_) => _handleCreate(),
                ),
              ),
              const SizedBox(width: AppSpace.x2),
              AppButton(
                label: 'Add queue',
                variant: AppButtonVariant.primary,
                loading: _busy,
                onPressed: _busy ? null : _handleCreate,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.x4),
          if (widget.queues.isEmpty)
            const EmptyState(
              compact: true,
              title: 'No queues created yet',
              subtitle: 'Add a queue above to start accepting check-ins.',
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: widget.queues.length,
              separatorBuilder: (_, __) => Divider(height: 1, color: t.border),
              itemBuilder: (context, index) {
                final queue = widget.queues[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.x3),
                  child: Wrap(
                    spacing: AppSpace.x2,
                    runSpacing: AppSpace.x2,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            queue.name,
                            style: context.textStyles.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: AppSpace.x2),
                          StatusPill(
                            label: queue.isActive ? 'Active' : 'Paused',
                            tone: queue.isActive
                                ? StatusPillTone.success
                                : StatusPillTone.neutral,
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: AppSpace.x2,
                        runSpacing: AppSpace.x2,
                        children: [
                          AppButton(
                            label: 'Rename',
                            compact: true,
                            variant: AppButtonVariant.secondary,
                            onPressed: _busy ? null : () => _renameQueue(queue),
                          ),
                          AppButton(
                            label: queue.isActive ? 'Pause' : 'Activate',
                            compact: true,
                            variant: AppButtonVariant.secondary,
                            onPressed: _busy
                                ? null
                                : () => _run(
                                      () => ref
                                          .read(staffRepositoryProvider)
                                          .updateQueue(
                                            queue.id,
                                            isActive: !queue.isActive,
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
                                          .deleteQueue(queue.id),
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

  Future<void> _handleCreate() async {
    final name = _newNameCtrl.text.trim();
    if (name.isEmpty) return;
    await _run(() async {
      await ref.read(staffRepositoryProvider).createQueue(name: name);
      _newNameCtrl.clear();
    });
  }
}
