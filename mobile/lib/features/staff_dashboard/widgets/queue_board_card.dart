import 'package:flutter/material.dart';

import '../../../core/widgets/queue_card.dart';
import '../../../data/models/staff_models.dart';

/// Feature-level wrapper delegating directly to the shared [QueueCard].
class QueueBoardCard extends StatelessWidget {
  const QueueBoardCard({
    super.key,
    required this.queue,
    required this.noShowMinutes,
    required this.busyKey,
    this.needsAction = false,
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
  Widget build(BuildContext context) {
    return QueueCard(
      queue: queue,
      noShowMinutes: noShowMinutes,
      busyKey: busyKey,
      needsAction: needsAction,
      onCallNext: onCallNext,
      onStart: onStart,
      onDone: onDone,
      onSkip: onSkip,
      onMoveBack: onMoveBack,
      onRemove: onRemove,
    );
  }
}
