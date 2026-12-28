import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:virtual_queue_mobile/core/theme/app_theme.dart';
import 'package:virtual_queue_mobile/data/models/enums.dart';
import 'package:virtual_queue_mobile/data/models/staff_models.dart';
import 'package:virtual_queue_mobile/features/staff_dashboard/widgets/queue_board_card.dart';

void main() {
  testWidgets('renders in-service, called, and waiting tickets and fires callbacks',
      (tester) async {
    int? calledQueueId;
    int? startedTicketId;
    int? doneTicketId;

    final queue = StaffQueue(
      id: 5,
      shopId: 1,
      name: 'Chair 1',
      isActive: true,
      tickets: [
        StaffTicket(
          id: 1,
          uuid: 'u-1',
          shopId: 1,
          queueId: 5,
          ticketNumber: 1,
          sortOrder: 1,
          customerName: 'Alice',
          partySize: 1,
          status: TicketStatus.inService,
          isWalkIn: true,
          startedAt: DateTime.now().subtract(const Duration(minutes: 4)),
        ),
        StaffTicket(
          id: 2,
          uuid: 'u-2',
          shopId: 1,
          queueId: 5,
          ticketNumber: 2,
          sortOrder: 2,
          customerName: 'Bob',
          partySize: 1,
          status: TicketStatus.called,
          isWalkIn: false,
          calledAt: DateTime.now().subtract(const Duration(minutes: 7)),
        ),
        StaffTicket(
          id: 3,
          uuid: 'u-3',
          shopId: 1,
          queueId: 5,
          ticketNumber: 3,
          sortOrder: 3,
          customerName: 'Charlie',
          partySize: 1,
          status: TicketStatus.waiting,
          isWalkIn: false,
          joinedAt: DateTime.now().subtract(const Duration(minutes: 2)),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildDarkTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: QueueBoardCard(
              queue: queue,
              noShowMinutes: 5,
              busyKey: null,
              needsAction: true,
              onCallNext: (id) => calledQueueId = id,
              onStart: (id) => startedTicketId = id,
              onDone: (id) => doneTicketId = id,
              onSkip: (_) {},
              onMoveBack: (_, __) {},
              onRemove: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Chair 1'), findsOneWidget);
    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('Walk-in'), findsOneWidget);
    expect(find.text('Bob'), findsOneWidget);
    expect(find.text('Charlie'), findsOneWidget);

    await tester.tap(find.text('Call next'));
    expect(calledQueueId, 5);

    await tester.ensureVisible(find.text('Done'));
    await tester.tap(find.text('Done'));
    expect(doneTicketId, 1);

    await tester.ensureVisible(find.text('Start service'));
    await tester.tap(find.text('Start service'));
    expect(startedTicketId, 2);
  });
}
