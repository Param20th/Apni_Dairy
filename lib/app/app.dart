import 'package:apni_dairy/core/routing/app_router.dart';
import 'package:apni_dairy/core/localization/locale_controller.dart';
import 'package:apni_dairy/core/theme/app_theme.dart';
import 'package:apni_dairy/l10n/app_localizations.dart';
import 'package:apni_dairy/features/home/application/storefront_config_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ApniDairyApp extends ConsumerWidget {
  const ApniDairyApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    debugShowCheckedModeBanner: false,
    onGenerateTitle: (context) => AppLocalizations.of(context)!.appName,
    theme: AppTheme.fromAppearance(
      ref.watch(appearanceProvider).valueOrNull ?? const {},
    ),
    locale: ref.watch(localeControllerProvider),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    routerConfig: ref.watch(appRouterProvider),
  );
}
