import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ice_rolls/l10n/app_localizations.dart';
import 'package:ice_rolls/screens/privacy_screen.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('polityka prywatności jest oznaczona jako szkic', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('pl'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PrivacyScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('SZKIC'), findsOneWidget);
    expect(find.text('Jakie dane zbieramy'), findsOneWidget);
  });
}
