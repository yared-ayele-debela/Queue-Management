import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:virtual_queue_mobile/core/network/api_exception.dart';
import 'package:virtual_queue_mobile/core/services/location_service.dart';
import 'package:virtual_queue_mobile/core/storage/app_storage.dart';
import 'package:virtual_queue_mobile/core/theme/app_theme.dart';
import 'package:virtual_queue_mobile/data/models/enums.dart';
import 'package:virtual_queue_mobile/data/models/public_shop.dart';
import 'package:virtual_queue_mobile/data/repositories/public_repository.dart';
import 'package:virtual_queue_mobile/features/customer/shop_join_screen.dart';

class _MockPublicRepository extends Mock implements PublicRepository {}

class _MockAppStorage extends Mock implements AppStorage {}

class _MockLocationService extends Mock implements LocationService {}

void main() {
  late _MockPublicRepository repo;
  late _MockAppStorage storage;
  late _MockLocationService location;

  setUp(() {
    repo = _MockPublicRepository();
    storage = _MockAppStorage();
    location = _MockLocationService();

    when(() => storage.getOrCreateDeviceToken())
        .thenAnswer((_) async => '11111111-1111-4111-8111-111111111111');
    when(() => storage.clearShopTicketUuid(any())).thenAnswer((_) async {});
    when(() => location.getSoftCoordinates()).thenAnswer((_) async => null);
  });

  testWidgets('renders queues, restaurant party size, and surfaces 422 code error',
      (tester) async {
    when(
      () => repo.fetchShop(
        'bistro',
        deviceToken: any(named: 'deviceToken'),
      ),
    ).thenAnswer(
      (_) async => const PublicShop(
        id: 2,
        name: 'Downtown Bistro',
        slug: 'bistro',
        type: ShopType.restaurant,
        timezone: 'UTC',
        address: '45 Market St',
        noShowMinutes: 5,
        status: ShopStatus.active,
        acceptingTickets: true,
        hasLocation: false,
        queues: [
          PublicQueueItem(id: 1, name: 'Main Dining', waitingCount: 2),
          PublicQueueItem(id: 2, name: 'Patio', waitingCount: 0),
        ],
        services: [],
      ),
    );

    when(
      () => repo.joinQueue(
        slug: any(named: 'slug'),
        name: any(named: 'name'),
        phone: any(named: 'phone'),
        queueId: any(named: 'queueId'),
        serviceId: any(named: 'serviceId'),
        partySize: any(named: 'partySize'),
        dailyCode: any(named: 'dailyCode'),
        deviceToken: any(named: 'deviceToken'),
        lat: any(named: 'lat'),
        lng: any(named: 'lng'),
      ),
    ).thenThrow(
      const ApiException(
        message: 'The given data was invalid.',
        statusCode: 422,
        fieldErrors: {
          'daily_code': ['Invalid daily code.'],
        },
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          publicRepositoryProvider.overrideWithValue(repo),
          appStorageProvider.overrideWithValue(storage),
          locationServiceProvider.overrideWithValue(location),
        ],
        child: MaterialApp(
          theme: buildLightTheme(),
          home: const ShopJoinScreen(slug: 'bistro'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Downtown Bistro'), findsNWidgets(2));
    expect(find.text('Main Dining'), findsOneWidget);
    expect(find.text('Patio'), findsOneWidget);
    expect(find.text('Party size'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Your name'),
      'Alex Morgan',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone number'),
      '+1 555 123 4567',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'In-shop daily code'),
      '0000',
    );

    await tester.ensureVisible(find.text('Join queue'));
    await tester.tap(find.text('Join queue'));
    await tester.pumpAndSettle();

    expect(find.text('Invalid daily code.'), findsOneWidget);
  });
}
