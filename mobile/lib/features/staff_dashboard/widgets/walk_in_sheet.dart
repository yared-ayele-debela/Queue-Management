import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../data/models/staff_models.dart';
import '../../../data/repositories/staff_repository.dart';

class WalkInSheet extends ConsumerStatefulWidget {
  const WalkInSheet({
    super.key,
    required this.queues,
    required this.services,
  });

  final List<StaffQueue> queues;
  final List<StaffService> services;

  @override
  ConsumerState<WalkInSheet> createState() => _WalkInSheetState();
}

class _WalkInSheetState extends ConsumerState<WalkInSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _partyCtrl = TextEditingController(text: '1');
  final _notesCtrl = TextEditingController();

  late List<StaffQueue> _activeQueues;
  late List<StaffService> _activeServices;
  int? _selectedQueueId;
  int? _selectedServiceId;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _activeQueues = widget.queues.where((q) => q.isActive).toList();
    _activeServices = widget.services.where((s) => s.isActive).toList();
    _selectedQueueId =
        _activeQueues.isNotEmpty ? _activeQueues.first.id : null;
    _selectedServiceId =
        _activeServices.isNotEmpty ? _activeServices.first.id : null;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _partyCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedQueueId == null) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ref.read(staffRepositoryProvider).addWalkIn(
            queueId: _selectedQueueId!,
            serviceId: _selectedServiceId,
            customerName: _nameCtrl.text,
            customerPhone: _phoneCtrl.text,
            partySize: int.tryParse(_partyCtrl.text.trim()) ?? 1,
            notes: _notesCtrl.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.firstValidationError ?? e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not add walk-in customer.');
    } finally {
      if (mounted) setState(() => _submitting = false);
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
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.x6,
                AppSpace.x4,
                AppSpace.x3,
                AppSpace.x2,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Add walk-in', style: context.textStyles.titleMedium),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: t.border),

            // Scrollable form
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
                      DropdownButtonFormField<int>(
                        initialValue: _selectedQueueId,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Queue'),
                        items: _activeQueues
                            .map(
                              (q) => DropdownMenuItem<int>(
                                value: q.id,
                                child: Text(q.name),
                              ),
                            )
                            .toList(),
                        onChanged: (val) =>
                            setState(() => _selectedQueueId = val),
                      ),
                      if (_activeServices.isNotEmpty) ...[
                        const SizedBox(height: AppSpace.x3),
                        DropdownButtonFormField<int?>(
                          initialValue: _selectedServiceId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Service (optional)',
                          ),
                          items: [
                            const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('General'),
                            ),
                            ..._activeServices.map(
                              (s) => DropdownMenuItem<int?>(
                                value: s.id,
                                child: Text(
                                  '${s.name} (${s.avgDurationMinutes}m)',
                                ),
                              ),
                            ),
                          ],
                          onChanged: (val) =>
                              setState(() => _selectedServiceId = val),
                        ),
                      ],
                      const SizedBox(height: AppSpace.x3),
                      AppTextField(
                        controller: _nameCtrl,
                        label: 'Customer name',
                        hintText: 'Sam Taylor',
                        validator: (v) => (v ?? '').trim().length < 2
                            ? 'Enter at least 2 characters.'
                            : null,
                      ),
                      const SizedBox(height: AppSpace.x3),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: AppTextField(
                              controller: _phoneCtrl,
                              keyboardType: TextInputType.phone,
                              label: 'Phone (optional)',
                              hintText: '+1 555 000 1234',
                            ),
                          ),
                          const SizedBox(width: AppSpace.x3),
                          Expanded(
                            child: AppTextField(
                              controller: _partyCtrl,
                              keyboardType: TextInputType.number,
                              tabular: true,
                              label: 'Party',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.x3),
                      AppTextField(
                        controller: _notesCtrl,
                        label: 'Notes (optional)',
                        hintText: 'Any preference or note',
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Fixed bottom buttons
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
              child: Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Cancel',
                      variant: AppButtonVariant.secondary,
                      onPressed: _submitting
                          ? null
                          : () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: AppSpace.x3),
                  Expanded(
                    flex: 2,
                    child: AppButton(
                      label: _submitting ? 'Adding...' : 'Add to queue',
                      variant: AppButtonVariant.primary,
                      loading: _submitting,
                      onPressed: _submitting || _activeQueues.isEmpty
                          ? null
                          : _submit,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
