import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ice_rolls/app.dart';
import 'package:ice_rolls/backend/backend.dart';
import 'package:ice_rolls/backend/offline_backend.dart';
import 'package:ice_rolls/state.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('bez połączenia nie ma logowania ani pieczątek', () async {
    final offline = OfflineBackend(reconnect: () async => null);
    expect(offline.isOffline, isTrue);
    expect(await offline.session().first, isNull);
    expect(await offline.menuItems().first, isNotEmpty);
    await expectLater(offline.signInWithGoogle(), throwsA(isA<AuthException>()));
    await expectLater(offline.signInWithEmail('a@b.pl', 'x'), throwsA(isA<AuthException>()));
    await expectLater(offline.addStamps('x', 1), throwsA(isA<AuthException>()));
  });

  testWidgets('pasek „Brak połączenia” i ponowna próba', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    var attempts = 0;
    Backend? next;
    final offline = OfflineBackend(
      reconnect: () async {
        attempts++;
        return next;
      },
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [backendProvider.overrideWith(() => BackendController(offline))],
        child: const IceRollsApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Brak połączenia z serwerem'), findsOneWidget);

    await tester.tap(find.text('Pieczątki').last);
    await tester.pumpAndSettle();
    expect(find.text('Kontynuuj z Google'), findsNothing);

    await tester.tap(find.text('Spróbuj ponownie'));
    await tester.pumpAndSettle();
    expect(attempts, 1);
    expect(find.text('Nadal brak połączenia'), findsOneWidget);

    next = LocalBackend();
    await tester.tap(find.text('Spróbuj ponownie'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('Brak połączenia z serwerem'), findsNothing);
    expect(find.text('Kontynuuj z Google'), findsOneWidget);
  });
}
