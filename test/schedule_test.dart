import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ice_rolls/backend/codec.dart';
import 'package:ice_rolls/data/schedule.dart';
import 'package:ice_rolls/l10n/app_localizations.dart';
import 'package:ice_rolls/screens/admin/admin_screen.dart';
import 'package:ice_rolls/screens/admin/schedule_screen.dart';
import 'package:ice_rolls/state.dart';

Widget _app(ProviderContainer container, Widget home) => UncontrolledProviderScope(
  container: container,
  child: MaterialApp(
    locale: const Locale('pl'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  ),
);

const _t11 = TimeOfDay(hour: 11, minute: 0);
const _t16 = TimeOfDay(hour: 16, minute: 0);
const _t2130 = TimeOfDay(hour: 21, minute: 30);

String? _copied;

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('tydzień zaczyna się w poniedziałek, id to jego data', () {
    expect(mondayOf(DateTime(2026, 12, 27, 18)), DateTime(2026, 12, 21));
    expect(mondayOf(DateTime(2026, 12, 21)), DateTime(2026, 12, 21));
    expect(weekKey(DateTime(2027, 1, 4)), '2027-01-04');
    expect(dayOfWeek(DateTime(2026, 12, 28), 6), DateTime(2027, 1, 3));
  });

  test('suma godzin na osobę i tekst grafiku', () {
    const shifts = [
      Shift(workerId: 'kuba', weekday: 0, start: _t16, end: _t2130),
      Shift(workerId: 'ola', weekday: 0, start: _t11, end: _t16),
      Shift(workerId: 'ola', weekday: 2, start: _t11, end: _t2130),
    ];
    expect(minutesPerWorker(shifts), {'kuba': 330, 'ola': 930});
    expect(formatDuration(330), '5 h 30 min');
    expect(formatDuration(480), '8 h');

    final text = scheduleText(
      monday: DateTime(2026, 12, 21),
      shifts: shifts,
      workers: const [
        Worker(id: 'ola', name: 'Ola'),
        Worker(id: 'kuba', name: 'Kuba'),
      ],
      dayNames: const ['Pon', 'Wt', 'Śr', 'Czw', 'Pt', 'Sob', 'Nd'],
      title: 'Grafik',
      dayOff: 'wolne',
    );
    expect(
      text,
      'Grafik 21.12–27.12\n'
      'Pon 21.12: Ola 11:00–16:00, Kuba 16:00–21:30\n'
      'Wt 22.12: wolne\n'
      'Śr 23.12: Ola 11:00–21:30\n'
      'Czw 24.12: wolne\n'
      'Pt 25.12: wolne\n'
      'Sob 26.12: wolne\n'
      'Nd 27.12: wolne\n'
      '\n'
      'Ola: 15 h 30 min\n'
      'Kuba: 5 h 30 min',
    );
  });

  test('zapis w bazie i odczyt, uszkodzone wpisy pominięte', () {
    const shifts = [Shift(workerId: 'ola', weekday: 4, start: _t11, end: _t16)];
    final data = Codec.shifts(shifts);
    expect(data, {
      'shifts': [
        {'workerId': 'ola', 'weekday': 4, 'start': '11:00', 'end': '16:00'},
      ],
    });
    final back = Codec.shiftsFrom({
      'shifts': [
        ...data['shifts'] as List,
        {'workerId': 'x', 'weekday': 9, 'start': '11:00', 'end': '12:00'},
        {'workerId': 'x', 'weekday': 1, 'start': '15:00', 'end': '12:00'},
        'śmieci',
      ],
    });
    expect(back, hasLength(1));
    expect(back.single.weekday, 4);
    expect(back.single.end, _t16);

    final w = Codec.workerFrom('ola', Codec.worker(const Worker(id: 'ola', name: 'Ola', colorIndex: 3, sortOrder: 10)));
    expect((w.name, w.colorIndex, w.sortOrder), ('Ola', 3, 10));
  });

  group('ekran', () {
    setUp(() {
      _copied = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async => call.method == 'Clipboard.setData' ? _copied = (call.arguments as Map)['text'] as String : null,
      );
    });

    Future<ProviderContainer> open(WidgetTester tester, {bool signIn = true}) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      if (signIn) await container.read(backendProvider).signInWithGoogle();
      await tester.pumpWidget(_app(container, StaffOnly(child: ScheduleScreen(initialDay: DateTime.now()))));
      await tester.pumpAndSettle();
      return container;
    }

    testWidgets('pokazuje zmiany tygodnia i sumy godzin (demo)', (tester) async {
      await open(tester);
      expect(find.text('Ola  11:00–16:00'), findsOneWidget);
      expect(find.text('Kuba  16:00–21:30'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Godziny w tygodniu'), 300);
      expect(find.text('15 h 30 min'), findsOneWidget);
    });

    testWidgets('dodanie zmiany i usunięcie', (tester) async {
      final container = await open(tester);
      final monday = mondayOf(DateTime.now());
      // Wtorek: pusty w danych demo.
      await tester.tap(find.byTooltip('Dodaj zmianę').at(1));
      await tester.pumpAndSettle();
      expect(find.text('Od 11:00'), findsOneWidget);
      await tester.tap(find.text('Zapisz'));
      await tester.pumpAndSettle();
      var week = await container.read(backendProvider).loadWeekShifts(monday);
      expect(week.where((s) => s.weekday == 1), hasLength(1));

      await tester.tap(find.text('Ola  11:00–16:00'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usuń zmianę'));
      await tester.pumpAndSettle();
      week = await container.read(backendProvider).loadWeekShifts(monday);
      expect(week.where((s) => s.weekday == 0), hasLength(1));
      expect(find.text('Ola  11:00–16:00'), findsNothing);
    });

    testWidgets('następny tydzień: kopia poprzedniego i grafik jako tekst', (tester) async {
      final container = await open(tester);
      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(find.text('Ola  11:00–16:00'), findsNothing);

      await tester.scrollUntilVisible(find.text('Skopiuj poprzedni tydzień'), 300);
      await tester.tap(find.text('Skopiuj poprzedni tydzień'));
      await tester.pumpAndSettle();
      final next = mondayOf(DateTime.now()).add(const Duration(days: 7));
      expect(await container.read(backendProvider).loadWeekShifts(next), hasLength(4));

      await tester.scrollUntilVisible(find.text('Kopiuj grafik jako tekst'), 300);
      await tester.tap(find.text('Kopiuj grafik jako tekst'));
      await tester.pumpAndSettle();
      expect(_copied, startsWith('Grafik pracy ${next.day}.'));
      expect(_copied, contains('Ola 11:00–16:00, Kuba 16:00–21:30'));
    });

    testWidgets('dodanie pracownika', (tester) async {
      final container = await open(tester);
      await tester.tap(find.byTooltip('Pracownicy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dodaj osobę'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Zuza');
      await tester.pump();
      await tester.tap(find.text('Zapisz'));
      await tester.pumpAndSettle();
      expect(find.text('Zuza'), findsOneWidget);
      final workers = (await tester.runAsync(() => container.read(backendProvider).workers().first))!;
      expect(workers.map((w) => w.name), ['Ola', 'Kuba', 'Zuza']);
    });

    testWidgets('bez konta obsługi grafiku nie widać', (tester) async {
      await open(tester, signIn: false);
      expect(find.textContaining('tylko dla obsługi sklepu'), findsOneWidget);
      expect(find.text('Ola  11:00–16:00'), findsNothing);
    });
  });
}
