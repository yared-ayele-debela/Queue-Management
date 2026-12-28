import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:virtual_queue_mobile/core/storage/app_storage.dart';
import 'package:virtual_queue_mobile/core/theme/app_theme.dart';
import 'package:virtual_queue_mobile/features/home/home_screen.dart';
import 'package:virtual_queue_mobile/features/staff_auth/staff_login_screen.dart';

class _MockAppStorage extends Mock implements AppStorage {}

void main() {
  testWidgets('Home and StaffLogin render cleanly at 360px width with 1.3x text',
      (tester) async {
    final storage = _MockAppStorage();
    when(() => storage.getStaffToken()).thenAnswer((_) async => null);
    when(() => storage.getRecentActiveTicket()).thenAnswer((_) async => null);

    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appStorageProvider.overrideWithValue(storage)],
        child: MaterialApp(
          theme: buildLightTheme(),
          builder: (ctx, child) => MediaQuery(
            data: MediaQuery.of(ctx).copyWith(
              textScaler: const TextScaler.linear(1.3),
            ),
            child: child!,
          ),
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Scan QR code'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appStorageProvider.overrideWithValue(storage)],
        child: MaterialApp(
          theme: buildDarkTheme(),
          builder: (ctx, child) => MediaQuery(
            data: MediaQuery.of(ctx).copyWith(
              textScaler: const TextScaler.linear(1.3),
            ),
            child: child!,
          ),
          home: const StaffLoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Staff sign in'), findsOneWidget);
  });
}
