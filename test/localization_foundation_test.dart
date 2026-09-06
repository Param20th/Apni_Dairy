import 'package:apni_dairy/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('all four customer languages are registered', () {
    expect(
      AppLocalizations.supportedLocales.map((locale) => locale.languageCode),
      containsAll(<String>['hi', 'en', 'pa', 'ur']),
    );
  });

  testWidgets('Urdu locale uses right-to-left layout', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('ur'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: Text('اپنی ڈیری')),
      ),
    );

    expect(
      Directionality.of(tester.element(find.text('اپنی ڈیری'))),
      TextDirection.rtl,
    );
  });
}
