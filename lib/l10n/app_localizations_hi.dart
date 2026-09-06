// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appName => 'अपनी दुकान';

  @override
  String get continueLabel => 'आगे बढ़ें';

  @override
  String get retry => 'दोबारा कोशिश करें';

  @override
  String get home => 'घर';

  @override
  String get products => 'सामान';

  @override
  String get myMilk => 'मेरा दूध';

  @override
  String get help => 'मदद';

  @override
  String get unknownTitle => 'यह पेज नहीं मिला';

  @override
  String get unknownMessage => 'लिंक सही नहीं है। घर वापस जाएँ।';

  @override
  String get goHome => 'घर जाएँ';

  @override
  String get configurationTitle => 'ऐप सेटअप बाकी है';

  @override
  String get configurationMessage =>
      'Supabase की जानकारी जोड़ने के बाद ईमेल लॉग इन चालू होगा।';

  @override
  String get welcomeTitle => 'दूध और डेयरी अब घर तक';

  @override
  String get welcomeBody => 'रोज़ का दूध सेट करें या जब ज़रूरत हो तब मंगाएँ।';

  @override
  String get start => 'शुरू करें';

  @override
  String get speak => 'सुनें';

  @override
  String get voiceOrder => 'बोलकर ऑर्डर करें';

  @override
  String get emptyTitle => 'अभी यहाँ कुछ नहीं है';

  @override
  String get emptyMessage => 'जानकारी उपलब्ध होते ही यहाँ दिखाई देगी।';

  @override
  String get errorTitle => 'कुछ ठीक नहीं हुआ';

  @override
  String get guestAction => 'मेहमान आ गए?';

  @override
  String get explore => 'खोजें';

  @override
  String get orders => 'ऑर्डर';

  @override
  String get account => 'खाता';

  @override
  String get cart => 'टोकरी';

  @override
  String get viewCart => 'टोकरी देखें';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count वस्तुएँ',
      one: '1 वस्तु',
      zero: 'कोई वस्तु नहीं',
    );
    return '$_temp0';
  }

  @override
  String get greeting => 'नमस्ते';

  @override
  String get homeQuestion => 'आज घर के लिए क्या चाहिए?';

  @override
  String get speakOrType => 'बोलें या लिखें…';

  @override
  String get voiceExample => 'जैसे — एक लीटर दूध';

  @override
  String get dailyLife => 'अपनी रोज़मर्रा';

  @override
  String get dailyMilk => 'रोज़ का दूध';

  @override
  String get dailyMilkSubtitle => 'दैनिक दूध की व्यवस्था';

  @override
  String get startDailyMilk => 'दैनिक दूध शुरू करें';

  @override
  String get guestSubtitle => 'आज की मात्रा बढ़ाएँ';

  @override
  String get reorder => 'फिर मंगाएँ';

  @override
  String get reorderSubtitle => 'पिछला ऑर्डर दोहराएँ';

  @override
  String get monthlyAccount => 'महीने का हिसाब';

  @override
  String get monthlyAccountSubtitle => 'बकाया देखें';

  @override
  String get householdGoods => 'घर का सामान';

  @override
  String get seeAll => 'सभी देखें';

  @override
  String get addressUnavailable => 'पता जोड़ें';

  @override
  String get language => 'भाषा';

  @override
  String get languageSubtitle => 'ऐप की भाषा चुनें';
}
