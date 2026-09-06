// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Panjabi Punjabi (`pa`).
class AppLocalizationsPa extends AppLocalizations {
  AppLocalizationsPa([String locale = 'pa']) : super(locale);

  @override
  String get appName => 'ਆਪਣੀ ਦੁਕਾਨ';

  @override
  String get continueLabel => 'ਅੱਗੇ ਵਧੋ';

  @override
  String get retry => 'ਦੁਬਾਰਾ ਕੋਸ਼ਿਸ਼ ਕਰੋ';

  @override
  String get home => 'ਮੁੱਖ';

  @override
  String get products => 'ਸਾਮਾਨ';

  @override
  String get myMilk => 'ਮੇਰਾ ਦੁੱਧ';

  @override
  String get help => 'ਮਦਦ';

  @override
  String get unknownTitle => 'ਇਹ ਪੰਨਾ ਨਹੀਂ ਮਿਲਿਆ';

  @override
  String get unknownMessage => 'ਇਹ ਲਿੰਕ ਸਹੀ ਨਹੀਂ ਹੈ। ਮੁੱਖ ਪੰਨੇ ਤੇ ਵਾਪਸ ਜਾਓ।';

  @override
  String get goHome => 'ਮੁੱਖ ਪੰਨੇ ਤੇ ਜਾਓ';

  @override
  String get configurationTitle => 'ਐਪ ਸੈੱਟਅੱਪ ਬਾਕੀ ਹੈ';

  @override
  String get configurationMessage =>
      'Supabase ਦੀ ਜਾਣਕਾਰੀ ਜੋੜਨ ਤੋਂ ਬਾਅਦ ਈਮੇਲ ਲੌਗ ਇਨ ਚੱਲੇਗਾ।';

  @override
  String get welcomeTitle => 'ਦੁੱਧ ਅਤੇ ਡੇਅਰੀ ਹੁਣ ਘਰ ਤੱਕ';

  @override
  String get welcomeBody => 'ਰੋਜ਼ ਦਾ ਦੁੱਧ ਸੈੱਟ ਕਰੋ ਜਾਂ ਲੋੜ ਵੇਲੇ ਮੰਗਵਾਓ।';

  @override
  String get start => 'ਸ਼ੁਰੂ ਕਰੋ';

  @override
  String get speak => 'ਸੁਣੋ';

  @override
  String get voiceOrder => 'ਬੋਲ ਕੇ ਆਰਡਰ ਕਰੋ';

  @override
  String get emptyTitle => 'ਹਾਲੇ ਇੱਥੇ ਕੁਝ ਨਹੀਂ ਹੈ';

  @override
  String get emptyMessage => 'ਜਾਣਕਾਰੀ ਉਪਲਬਧ ਹੋਣ ਤੇ ਇੱਥੇ ਦਿਖੇਗੀ।';

  @override
  String get errorTitle => 'ਕੁਝ ਠੀਕ ਨਹੀਂ ਹੋਇਆ';

  @override
  String get guestAction => 'ਮਹਿਮਾਨ ਆਏ ਹਨ?';

  @override
  String get explore => 'ਖੋਜੋ';

  @override
  String get orders => 'ਆਰਡਰ';

  @override
  String get account => 'ਖਾਤਾ';

  @override
  String get cart => 'ਟੋਕਰੀ';

  @override
  String get viewCart => 'ਟੋਕਰੀ ਵੇਖੋ';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ਚੀਜ਼ਾਂ',
      one: '1 ਚੀਜ਼',
      zero: 'ਕੋਈ ਚੀਜ਼ ਨਹੀਂ',
    );
    return '$_temp0';
  }

  @override
  String get greeting => 'ਸਤ ਸ੍ਰੀ ਅਕਾਲ';

  @override
  String get homeQuestion => 'ਅੱਜ ਘਰ ਲਈ ਕੀ ਚਾਹੀਦਾ ਹੈ?';

  @override
  String get speakOrType => 'ਬੋਲੋ ਜਾਂ ਲਿਖੋ…';

  @override
  String get voiceExample => 'ਜਿਵੇਂ — ਇੱਕ ਲੀਟਰ ਦੁੱਧ';

  @override
  String get dailyLife => 'ਆਪਣੀ ਰੋਜ਼ਮੱਰਾ';

  @override
  String get dailyMilk => 'ਰੋਜ਼ ਦਾ ਦੁੱਧ';

  @override
  String get dailyMilkSubtitle => 'ਰੋਜ਼ਾਨਾ ਦੁੱਧ ਦੀ ਵਿਵਸਥਾ';

  @override
  String get startDailyMilk => 'ਰੋਜ਼ ਦਾ ਦੁੱਧ ਸ਼ੁਰੂ ਕਰੋ';

  @override
  String get guestSubtitle => 'ਅੱਜ ਦੀ ਮਾਤਰਾ ਵਧਾਓ';

  @override
  String get reorder => 'ਫਿਰ ਮੰਗਵਾਓ';

  @override
  String get reorderSubtitle => 'ਪਿਛਲਾ ਆਰਡਰ ਦੁਹਰਾਓ';

  @override
  String get monthlyAccount => 'ਮਹੀਨੇ ਦਾ ਹਿਸਾਬ';

  @override
  String get monthlyAccountSubtitle => 'ਬਕਾਇਆ ਵੇਖੋ';

  @override
  String get householdGoods => 'ਘਰ ਦਾ ਸਾਮਾਨ';

  @override
  String get seeAll => 'ਸਭ ਵੇਖੋ';

  @override
  String get addressUnavailable => 'ਪਤਾ ਜੋੜੋ';

  @override
  String get language => 'ਭਾਸ਼ਾ';

  @override
  String get languageSubtitle => 'ਐਪ ਦੀ ਭਾਸ਼ਾ ਚੁਣੋ';
}
