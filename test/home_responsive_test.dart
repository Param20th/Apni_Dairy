import 'package:apni_dairy/features/home/presentation/home_screen.dart';
import 'package:apni_dairy/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final width in <double>[360, 390, 430]) {
    testWidgets('home has no layout exception at ${width.toInt()}dp', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            locale: Locale('hi'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: HomeScreen(),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('अपनी रोज़मर्रा'), findsOneWidget);
      expect(find.text('अपनी दुकान,\nअपनों के लिए।'), findsOneWidget);
      expect(find.text('ताज़गी'), findsOneWidget);
      expect(find.text('भरोसा'), findsOneWidget);
      expect(find.text('समय पर'), findsOneWidget);
      expect(find.text('अपनापन'), findsOneWidget);
      expect(find.textContaining('OFF'), findsNothing);
    });
  }
}
