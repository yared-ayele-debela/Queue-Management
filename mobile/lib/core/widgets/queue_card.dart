import 'package:flutter/material.dart';

import '../../data/models/staff_models.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';
import 'empty_state.dart';
import 'responsive_center.dart';
import 'stat_ring.dart';

/// Queue card displayed inside the charcoal dashboard panel.
///
/// The queue needing action is styled golden (`#F8D061`) with dark text;
/// other queues are outlined on charcoal with light text.
class QueueCard extends StatefulWidget {
  const QueueCard({
    super.key,
    required this.queue,
    required this.noShowMinutes,
    required this.busyKey,
    required this.needsAction,
    required this.onCallNext,
    required this.onStart,
    required this.onDone,
    required this.onSkip,
    required this.onMoveBack,
    required this.onRemove,
  });

  final StaffQueue queue;
  final int noShowMinutes;
  final String? busyKey;
  final bool needsAction;
  final void Function(int queueId) onCallNext;
  final void Function(int ticketId) onStart;
  final void Function(int ticketId) onDone;
  final void Function(int ticketId) onSkip;
  final void Function(int ticketId, int positions) onMoveBack;
  final void Function(int ticketId) onRemove;

  @override
  State<QueueCard> createState() => _QueueCardState();
}

class _QueueCardState extends State<QueueCard> {
  int _movePositions = 2;

  int _minutesSince(DateTime? dt) {
    if (dt == null) return 0;
    final mins = DateTime.now().difference(dt).inMinutes;
    return mins < 0 ? 0 : mins;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final queue = widget.queue;
    final inService = queue.inServiceTickets;
    final called = queue.calledTickets;
    final waiting = queue.waitingTickets;
    final isGolden = widget.needsAction;
    final callBusy = widget.busyKey == 'call-${queue.id}';

    final bg = isGolden ? t.accent : t.panelSurface;
    final border = isGolden ? t.accent : t.panelBorder;
    final fg = isGolden ? t.onAccent : t.onPanel;
    final muted = isGolden
        ? t.onAccent.withValues(alpha: 0.72)
        : t.onPanelMuted;
    final innerBg = isGolden
        ? t.onAccent.withValues(alpha: 0.08)
        : t.panelInnerSurface;
    final innerBorder = isGolden
        ? t.onAccent.withValues(alpha: 0.16)
        : t.panelBorder;

    final currentCustomer = inService.isNotEmpty
        ? inService.first
        : (called.isNotEmpty ? called.first : null);
    final nextCustomer = waiting.isNotEmpty ? waiting.first : null;
    final totalActive = inService.length + called.length + waiting.length;
    final denominator = totalActive > 0 ? totalActive.toDouble() : 1.0;

    return Container(
      padding: const EdgeInsets.all(AppSpace.x5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: border, width: isGolden ? 1.5 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Queue header + Call next action
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpace.x2,
                      runSpacing: AppSpace.x1,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          queue.name,
                          style: context.textStyles.titleMedium?.copyWith(
                            color: fg,
                          ),
                        ),
                        if (!queue.isActive)
                          StatusPill(
                            label: 'Paused',
                            tone: isGolden
                                ? StatusPillTone.onAccent
                                : StatusPillTone.panel,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.x1),
                    Text(
                      currentCustomer != null
                          ? 'Now: #${currentCustomer.ticketNumber} ${currentCustomer.customerName}'
                          : 'No active customer',
                      style: context.textStyles.bodySmall?.copyWith(
                        color: muted,
                        fontFeatures: AppTypography.tabular,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.x2),
              AppButton(
                label: callBusy ? 'Calling...' : 'Call next',
                compact: true,
                variant: AppButtonVariant.primary,
                onAccent: isGolden,
                onPanel: !isGolden,
                loading: callBusy,
                onPressed: waiting.isEmpty || callBusy
                    ? null
                    : () => widget.onCallNext(queue.id),
              ),
            ],
          ),

          const SizedBox(height: AppSpace.x4),

          // Three stat rings: Waiting, Called, In service
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.x3,
              vertical: AppSpace.x4,
            ),
            decoration: BoxDecoration(
              color: innerBg,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: innerBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(
                  child: StatRing(
                    count: waiting.length,
                    label: 'Waiting',
                    progress: waiting.length / denominator,
                    ringColor: isGolden ? t.onAccent : t.accent,
                    trackColor: isGolden
                        ? t.onAccent.withValues(alpha: 0.16)
                        : t.panelBorder,
                    textColor: fg,
                    mutedColor: muted,
                  ),
                ),
                Expanded(
                  child: StatRing(
                    count: called.length,
                    label: 'Called',
                    progress: called.length / denominator,
                    ringColor: isGolden ? t.onAccent : t.accent,
                    trackColor: isGolden
                        ? t.onAccent.withValues(alpha: 0.16)
                        : t.panelBorder,
                    textColor: fg,
                    mutedColor: muted,
                  ),
                ),
                Expanded(
                  child: StatRing(
                    count: inService.length,
                    label: 'In service',
                    progress: inService.length / denominator,
                    ringColor: isGolden ? t.success : t.success,
                    trackColor: isGolden
                        ? t.onAccent.withValues(alpha: 0.16)
                        : t.panelBorder,
                    textColor: fg,
                    mutedColor: muted,
                  ),
                ),
              ],
            ),
          ),

          // Next customer summary strip
          if (nextCustomer != null) ...[
            const SizedBox(height: AppSpace.x3),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.x4,
                vertical: AppSpace.x3,
              ),
              decoration: BoxDecoration(
                color: innerBg,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: innerBorder),
              ),
              child: Row(
                children: [
                  Text(
                    'Next up',
                    style: context.textStyles.bodySmall?.copyWith(
                      color: muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: AppSpace.x2),
                  Expanded(
                    child: Text(
                      '#${nextCustomer.ticketNumber} ${nextCustomer.customerName}',
                      overflow: TextOverflow.ellipsis,
                      style: context.textStyles.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: AppTypography.tabular,
                        color: fg,
                      ),
                    ),
                  ),
                  Text(
                    '${_minutesSince(nextCustomer.joinedAt)}m',
                    style: context.textStyles.bodySmall?.copyWith(
                      color: muted,
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // In service tickets
          if (inService.isNotEmpty) ...[
            const SizedBox(height: AppSpace.x4),
            _SectionCaption(label: 'In service', color: muted),
            const SizedBox(height: AppSpace.x2),
            for (final ticket in inService) ...[
              _buildInServiceItem(
                context,
                ticket,
                isGolden: isGolden,
                fg: fg,
                muted: muted,
                innerBg: innerBg,
                innerBorder: innerBorder,
              ),
              const SizedBox(height: AppSpace.x2),
            ],
          ],

          // Called tickets
          if (called.isNotEmpty) ...[
            const SizedBox(height: AppSpace.x3),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _SectionCaption(label: 'Called', color: muted),
                _MoveBackPicker(
                  value: _movePositions,
                  textColor: fg,
                  mutedColor: muted,
                  dropdownBg: isGolden ? t.surface : t.panelInnerSurface,
                  onChanged: (v) => setState(() => _movePositions = v),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.x2),
            for (final ticket in called) ...[
              _buildCalledItem(
                context,
                ticket,
                isGolden: isGolden,
                fg: fg,
                muted: muted,
                innerBg: innerBg,
                innerBorder: innerBorder,
              ),
              const SizedBox(height: AppSpace.x2),
            ],
          ],

          // Waiting list or compact empty state explaining why Call next is disabled
          const SizedBox(height: AppSpace.x3),
          _SectionCaption(
            label: 'Waiting (${waiting.length})',
            color: muted,
          ),
          const SizedBox(height: AppSpace.x2),
          if (waiting.isEmpty)
            EmptyState(
              compact: true,
              onAccent: isGolden,
              onPanel: !isGolden,
              title: 'No one is waiting',
              subtitle: 'Call next is disabled until someone joins ${queue.name}.',
            )
          else
            for (var idx = 0; idx < waiting.length; idx++) ...[
              _buildWaitingItem(
                context,
                waiting[idx],
                rank: idx + 1,
                isGolden: isGolden,
                fg: fg,
                muted: muted,
                innerBg: innerBg,
                innerBorder: innerBorder,
              ),
              if (idx < waiting.length - 1) const SizedBox(height: AppSpace.x2),
            ],
        ],
      ),
    );
  }

  Widget _buildInServiceItem(
    BuildContext context,
    StaffTicket ticket, {
    required bool isGolden,
    required Color fg,
    required Color muted,
    required Color innerBg,
    required Color innerBorder,
  }) {
    final doneBusy = widget.busyKey == 'done-${ticket.id}';
    final removeBusy = widget.busyKey == 'remove-${ticket.id}';

    return Container(
      padding: const EdgeInsets.all(AppSpace.x4),
      decoration: BoxDecoration(
        color: innerBg,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: innerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TicketMetaHeader(ticket: ticket, fg: fg, isGolden: isGolden),
          const SizedBox(height: AppSpace.x1),
          Text(
            '${ticket.service?.name ?? 'General'}'
            '${ticket.customerPhone != null ? ' · ${ticket.customerPhone}' : ''}'
            ' · ${_minutesSince(ticket.startedAt)}m in service',
            style: context.textStyles.bodySmall?.copyWith(
              color: muted,
              fontFeatures: AppTypography.tabular,
            ),
          ),
          if (ticket.notes != null && ticket.notes!.isNotEmpty) ...[
            const SizedBox(height: AppSpace.x1),
            Text(
              ticket.notes!,
              style: context.textStyles.bodySmall?.copyWith(
                color: muted,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          const SizedBox(height: AppSpace.x3),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: doneBusy ? 'Saving...' : 'Done',
                  compact: true,
                  variant: AppButtonVariant.primary,
                  onAccent: isGolden,
                  onPanel: !isGolden,
                  loading: doneBusy,
                  onPressed: doneBusy ? null : () => widget.onDone(ticket.id),
                ),
              ),
              const SizedBox(width: AppSpace.x2),
              Expanded(
                child: AppButton(
                  label: 'Remove',
                  compact: true,
                  variant: AppButtonVariant.destructive,
                  onAccent: isGolden,
                  onPanel: !isGolden,
                  onPressed:
                      removeBusy ? null : () => widget.onRemove(ticket.id),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCalledItem(
    BuildContext context,
    StaffTicket ticket, {
    required bool isGolden,
    required Color fg,
    required Color muted,
    required Color innerBg,
    required Color innerBorder,
  }) {
    final elapsed = _minutesSince(ticket.calledAt);
    final overdue = elapsed >= widget.noShowMinutes;
    final startBusy = widget.busyKey == 'start-${ticket.id}';
    final moveBusy = widget.busyKey == 'move-${ticket.id}';
    final skipBusy = widget.busyKey == 'skip-${ticket.id}';
    final doneBusy = widget.busyKey == 'done-${ticket.id}';
    final removeBusy = widget.busyKey == 'remove-${ticket.id}';

    return Container(
      padding: const EdgeInsets.all(AppSpace.x4),
      decoration: BoxDecoration(
        color: innerBg,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: innerBorder),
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
                    _TicketMetaHeader(
                      ticket: ticket,
                      fg: fg,
                      isGolden: isGolden,
                    ),
                    const SizedBox(height: AppSpace.x1),
                    Text(
                      '${ticket.service?.name ?? 'General'}'
                      '${ticket.customerPhone != null ? ' · ${ticket.customerPhone}' : ''}',
                      style: context.textStyles.bodySmall?.copyWith(
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.x2),
              StatusPill(
                label: overdue
                    ? 'Overdue ${elapsed}m'
                    : 'Called ${elapsed}m ago',
                icon: overdue ? Icons.warning_amber_rounded : null,
                tone: overdue
                    ? StatusPillTone.error
                    : (isGolden
                        ? StatusPillTone.onAccent
                        : StatusPillTone.panel),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.x3),
          AppButton(
            label: startBusy ? 'Starting...' : 'Start service',
            compact: true,
            expand: true,
            variant: AppButtonVariant.primary,
            onAccent: isGolden,
            onPanel: !isGolden,
            loading: startBusy,
            onPressed: startBusy ? null : () => widget.onStart(ticket.id),
          ),
          const SizedBox(height: AppSpace.x2),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Move back $_movePositions',
                  compact: true,
                  variant: AppButtonVariant.secondary,
                  onAccent: isGolden,
                  onPanel: !isGolden,
                  onPressed: moveBusy
                      ? null
                      : () => widget.onMoveBack(ticket.id, _movePositions),
                ),
              ),
              const SizedBox(width: AppSpace.x2),
              Expanded(
                child: AppButton(
                  label: 'Skip',
                  compact: true,
                  variant: AppButtonVariant.secondary,
                  onAccent: isGolden,
                  onPanel: !isGolden,
                  onPressed: skipBusy ? null : () => widget.onSkip(ticket.id),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.x2),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Mark done',
                  compact: true,
                  variant: AppButtonVariant.secondary,
                  onAccent: isGolden,
                  onPanel: !isGolden,
                  onPressed: doneBusy ? null : () => widget.onDone(ticket.id),
                ),
              ),
              const SizedBox(width: AppSpace.x2),
              Expanded(
                child: AppButton(
                  label: 'Remove',
                  compact: true,
                  variant: AppButtonVariant.destructive,
                  onAccent: isGolden,
                  onPanel: !isGolden,
                  onPressed:
                      removeBusy ? null : () => widget.onRemove(ticket.id),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWaitingItem(
    BuildContext context,
    StaffTicket ticket, {
    required int rank,
    required bool isGolden,
    required Color fg,
    required Color muted,
    required Color innerBg,
    required Color innerBorder,
  }) {
    final t = context.tokens;
    final startBusy = widget.busyKey == 'start-${ticket.id}';
    final moveBusy = widget.busyKey == 'move-${ticket.id}';
    final skipBusy = widget.busyKey == 'skip-${ticket.id}';
    final removeBusy = widget.busyKey == 'remove-${ticket.id}';

    return Container(
      padding: const EdgeInsets.all(AppSpace.x4),
      decoration: BoxDecoration(
        color: innerBg,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: innerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isGolden ? t.dark : t.accent,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$rank',
                  style: context.textStyles.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTypography.tabular,
                    color: isGolden ? t.onDark : t.onAccent,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.x2),
              Expanded(
                child: _TicketMetaHeader(
                  ticket: ticket,
                  fg: fg,
                  isGolden: isGolden,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.x1),
          Text(
            '${ticket.service?.name ?? 'General'}'
            '${ticket.customerPhone != null ? ' · ${ticket.customerPhone}' : ''}'
            '${ticket.partySize > 1 ? ' · Party of ${ticket.partySize}' : ''}'
            ' · ${_minutesSince(ticket.joinedAt)}m ago',
            style: context.textStyles.bodySmall?.copyWith(
              color: muted,
              fontFeatures: AppTypography.tabular,
            ),
          ),
          if (ticket.notes != null && ticket.notes!.isNotEmpty) ...[
            const SizedBox(height: AppSpace.x1),
            Text(
              ticket.notes!,
              style: context.textStyles.bodySmall?.copyWith(
                color: muted,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          const SizedBox(height: AppSpace.x3),
          Wrap(
            spacing: AppSpace.x2,
            runSpacing: AppSpace.x2,
            children: [
              AppButton(
                label: 'Start',
                compact: true,
                variant: AppButtonVariant.primary,
                onAccent: isGolden,
                onPanel: !isGolden,
                onPressed: startBusy ? null : () => widget.onStart(ticket.id),
              ),
              AppButton(
                label: '-$_movePositions',
                compact: true,
                variant: AppButtonVariant.secondary,
                onAccent: isGolden,
                onPanel: !isGolden,
                onPressed: moveBusy
                    ? null
                    : () => widget.onMoveBack(ticket.id, _movePositions),
              ),
              AppButton(
                label: 'Skip',
                compact: true,
                variant: AppButtonVariant.secondary,
                onAccent: isGolden,
                onPanel: !isGolden,
                onPressed: skipBusy ? null : () => widget.onSkip(ticket.id),
              ),
              AppButton(
                label: 'Remove',
                compact: true,
                variant: AppButtonVariant.destructive,
                onAccent: isGolden,
                onPanel: !isGolden,
                onPressed: removeBusy ? null : () => widget.onRemove(ticket.id),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionCaption extends StatelessWidget {
  const _SectionCaption({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: context.textStyles.bodySmall?.copyWith(
        fontWeight: FontWeight.w700,
        fontFeatures: AppTypography.tabular,
        color: color,
      ),
    );
  }
}

class _MoveBackPicker extends StatelessWidget {
  const _MoveBackPicker({
    required this.value,
    required this.textColor,
    required this.mutedColor,
    required this.dropdownBg,
    required this.onChanged,
  });

  final int value;
  final Color textColor;
  final Color mutedColor;
  final Color dropdownBg;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Move back',
          style: context.textStyles.bodySmall?.copyWith(color: mutedColor),
        ),
        const SizedBox(width: AppSpace.x2),
        DropdownButton<int>(
          value: value,
          isDense: true,
          dropdownColor: dropdownBg,
          underline: const SizedBox.shrink(),
          iconEnabledColor: textColor,
          style: context.textStyles.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            fontFeatures: AppTypography.tabular,
            color: textColor,
          ),
          items: const [1, 2, 3, 5]
              .map((n) => DropdownMenuItem<int>(value: n, child: Text('$n')))
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ],
    );
  }
}

class _TicketMetaHeader extends StatelessWidget {
  const _TicketMetaHeader({
    required this.ticket,
    required this.fg,
    required this.isGolden,
  });

  final StaffTicket ticket;
  final Color fg;
  final bool isGolden;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpace.x2,
      runSpacing: AppSpace.x1,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '#${ticket.ticketNumber}',
          style: context.textStyles.bodyLarge?.copyWith(
            fontWeight: FontWeight.w700,
            fontFeatures: AppTypography.tabular,
            color: fg,
          ),
        ),
        Text(
          ticket.customerName,
          style: context.textStyles.bodyLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
        if (ticket.isWalkIn)
          StatusPill(
            label: 'Walk-in',
            tone: isGolden ? StatusPillTone.onAccent : StatusPillTone.panel,
          ),
      ],
    );
  }
}
