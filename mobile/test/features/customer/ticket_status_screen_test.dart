import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:virtual_queue_mobile/core/realtime/reverb_client.dart';
import 'package:virtual_queue_mobile/core/services/alert_service.dart';
import 'package:virtual_queue_mobile/core/storage/app_storage.dart';
import 'package:virtual_queue_mobile/core/theme/app_theme.dart';
import 'package:virtual_queue_mobile/data/models/enums.dart';
import 'package:virtual_queue_mobile/data/models/public_ticket.dart';
import 'package:virtual_queue_mobile/data/repositories/public_repository.dart';
import 'package:virtual_queue_mobile/features/customer/ticket_status_screen.dart';

class _MockPublicRepository extends Mock implements PublicRepository {}

class _MockAppStorage extends Mock implements AppStorage {}

class _MockAlertService extends Mock implements AlertService {}

class _NoopReverbClient extends ReverbClient {
  _NoopReverbClient()
      : super(
          channelName: 'ticket.test',
          eventName: 'ticket.updated',
          onEvent: (_) {},
        );

  @override
  void connect() {}
}

class _FakeReverbFactory extends Mock implements ReverbFactory {
  @override
  ReverbClient createTicketClient({
    required String ticketUuid,
    required void Function(Map<String, dynamic> payload) onTicketUpdated,
    void Function(bool connected)? onConnectionChanged,
  }) {
    return _NoopReverbClient();
  }
}

void main() {
  setUpAll(() {
    registerFallbackValue(TurnAlertLevel.near);
  });

  testWidgets('displays called callout, triggers alert, and confirms cancellation',
      (tester) async {
    final repo = _MockPublicRepository();
    final storage = _MockAppStorage();
    final alerts = _MockAlertService();

    when(() => storage.getSoundAlertsEnabled()).thenAnswer((_) async => true);
    when(() => storage.getOrCreateDeviceToken())
        .thenAnswer((_) async => '11111111-1111-4111-8111-111111111111');
    when(() => storage.clearShopTicketUuid(any())).thenAnswer((_) async {});
    when(() => alerts.initialize()).thenAnswer((_) async {});
    when(
      () => alerts.notifyTurn(
        level: any(named: 'level'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        soundEnabled: any(named: 'soundEnabled'),
      ),
    ).thenAnswer((_) async {});

    const calledTicket = PublicTicket(
      uuid: 'uuid-called',
      ticketNumber: 12,
      status: TicketStatus.called,
      customerName: 'Jordan',
      partySize: 1,
      position: 0,
      waitingAhead: 0,
      estimatedWaitMinutes: 0,
      canCancel: true,
      shop: TicketShopSummary(
        name: 'Classic Cuts',
        slug: 'classic-cuts',
        type: ShopType.barbershop,
        noShowMinutes: 5,
        notifyBeforeCount: 1,
      ),
      queue: TicketQueueSummary(id: 1, name: 'Chair 1'),
    );

    const cancelledTicket = PublicTicket(
      uuid: 'uuid-called',
      ticketNumber: 12,
      status: TicketStatus.cancelled,
      customerName: 'Jordan',
      partySize: 1,
      canCancel: false,
      shop: TicketShopSummary(
        name: 'Classic Cuts',
        slug: 'classic-cuts',
        type: ShopType.barbershop,
        noShowMinutes: 5,
        notifyBeforeCount: 1,
      ),
      queue: TicketQueueSummary(id: 1, name: 'Chair 1'),
    );

    when(() => repo.fetchTicket('uuid-called'))
        .thenAnswer((_) async => calledTicket);
    when(
      () => repo.cancelTicket(
        'uuid-called',
        deviceToken: any(named: 'deviceToken'),
      ),
    ).thenAnswer((_) async => cancelledTicket);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          publicRepositoryProvider.overrideWithValue(repo),
          appStorageProvider.overrideWithValue(storage),
          alertServiceProvider.overrideWithValue(alerts),
          reverbFactoryProvider.overrideWithValue(_FakeReverbFactory()),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const TicketStatusScreen(ticketUuid: 'uuid-called'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('#12'), findsOneWidget);
    expect(find.text('Please head to Chair 1 now!'), findsOneWidget);
    expect(find.text('Your spot is held for 5 minutes.'), findsOneWidget);

    verify(
      () => alerts.notifyTurn(
        level: TurnAlertLevel.called,
        title: "It's your turn!",
        body: any(named: 'body'),
        soundEnabled: true,
      ),
    ).called(1);

    await tester.ensureVisible(find.text('Leave queue'));
    await tester.tap(find.text('Leave queue'));
    await tester.pumpAndSettle();

    expect(find.text('Leave queue?'), findsOneWidget);
    await tester.tap(find.text('Yes, leave'));
    await tester.pumpAndSettle();

    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Join Classic Cuts again'), findsOneWidget);
  });
}
