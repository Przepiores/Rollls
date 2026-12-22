import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ice_rolls/backend/backend.dart';
import 'package:ice_rolls/l10n/app_localizations.dart';
import 'package:ice_rolls/screens/admin/admin_screen.dart';
import 'package:ice_rolls/state.dart';

/// Udaje bazę w chmurze, żeby panel pokazał sekcję wgrywania menu.
class _RemoteLike extends LocalBackend {
  _RemoteLike({required this.hasMenu});
  bool hasMenu;
  var uploads = 0;

  @override
  bool get isRemote => true;
  @override
  Future<bool> hasMenuData() async => hasMenu;
  @override
  Future<int> uploadBundledData() async {
    uploads++;
    hasMenu = true;
    return 3;
  }
}

Future<ProviderContainer> _open(WidgetTester tester, _RemoteLike backend) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(overrides: [backendProvider.overrideWith(() => BackendController(backend))]);
  addTearDown(container.dispose);
  await backend.signInWithGoogle();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: const Locale('pl'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const AdminScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('pusta baza: wgranie menu bez pytania', (tester) async {
    final backend = _RemoteLike(hasMenu: false);
    await _open(tester, backend);
    await tester.scrollUntilVisible(find.text('Wgraj menu do bazy'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wgraj menu do bazy'));
    await tester.pumpAndSettle();
    expect(backend.uploads, 1);
    expect(find.text('Dopisz brakujące pozycje'), findsOneWidget);
  });

  testWidgets('baza z menu: tylko brakujące i po potwierdzeniu', (tester) async {
    final backend = _RemoteLike(hasMenu: true);
    await _open(tester, backend);
    expect(find.text('Wgraj menu do bazy'), findsNothing);
    await tester.scrollUntilVisible(find.text('Dopisz brakujące pozycje'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dopisz brakujące pozycje'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anuluj'));
    await tester.pumpAndSettle();
    expect(backend.uploads, 0);

    await tester.tap(find.text('Dopisz brakujące pozycje'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dopisz'));
    await tester.pumpAndSettle();
    expect(backend.uploads, 1);
  });
}
