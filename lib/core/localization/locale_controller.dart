import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _localePreferenceKey = 'preferred_locale';

final localeControllerProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

class LocaleController extends Notifier<Locale> {
  @override
  Locale build() {
    _restore();
    return const Locale('hi');
  }

  Future<void> _restore() async {
    final preferences = await SharedPreferences.getInstance();
    final languageCode = preferences.getString(_localePreferenceKey);
    if (languageCode != null &&
        const {'hi', 'en', 'pa', 'ur'}.contains(languageCode)) {
      state = Locale(languageCode);
    }
  }

  Future<void> select(Locale locale) async {
    if (!const {'hi', 'en', 'pa', 'ur'}.contains(locale.languageCode)) return;
    state = locale;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_localePreferenceKey, locale.languageCode);
  }
}
