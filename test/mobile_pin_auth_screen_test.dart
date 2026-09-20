import 'package:apni_dairy/features/auth/presentation/mobile_pin_auth_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('mobile PIN login fits a 390dp Hindi viewport', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          locale: Locale('hi'),
          supportedLocales: [Locale('hi'), Locale('en')],
          localizationsDelegates: [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MobilePinAuthScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('लॉग इन करें'), findsNWidgets(2));
    expect(find.text('नया खाता बनाएँ'), findsOneWidget);

    for (final button in find.byType(OutlinedButton).evaluate()) {
      expect(tester.getRect(find.byWidget(button.widget)).right, lessThanOrEqualTo(390));
    }
    for (final field in find.byType(TextFormField).evaluate()) {
      expect(tester.getRect(find.byWidget(field.widget)).right, lessThanOrEqualTo(390));
    }
  });
}
