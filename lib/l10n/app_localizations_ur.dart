// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Urdu (`ur`).
class AppLocalizationsUr extends AppLocalizations {
  AppLocalizationsUr([String locale = 'ur']) : super(locale);

  @override
  String get appName => 'اپنی دکان';

  @override
  String get continueLabel => 'آگے بڑھیں';

  @override
  String get retry => 'دوبارہ کوشش کریں';

  @override
  String get home => 'مرکزی';

  @override
  String get products => 'سامان';

  @override
  String get myMilk => 'میرا دودھ';

  @override
  String get help => 'مدد';

  @override
  String get unknownTitle => 'یہ صفحہ نہیں ملا';

  @override
  String get unknownMessage => 'یہ لنک درست نہیں ہے۔ مرکزی صفحے پر واپس جائیں۔';

  @override
  String get goHome => 'مرکزی صفحے پر جائیں';

  @override
  String get configurationTitle => 'ایپ سیٹ اپ باقی ہے';

  @override
  String get configurationMessage =>
      'Supabase کی معلومات شامل کرنے کے بعد ای میل لاگ اِن کام کرے گا۔';

  @override
  String get welcomeTitle => 'دودھ اور ڈیری اب گھر تک';

  @override
  String get welcomeBody => 'روز کا دودھ مقرر کریں یا ضرورت کے وقت منگوائیں۔';

  @override
  String get start => 'شروع کریں';

  @override
  String get speak => 'سنیں';

  @override
  String get voiceOrder => 'بول کر آرڈر کریں';

  @override
  String get emptyTitle => 'ابھی یہاں کچھ نہیں ہے';

  @override
  String get emptyMessage => 'معلومات دستیاب ہوتے ہی یہاں دکھائی دیں گی۔';

  @override
  String get errorTitle => 'کچھ درست نہیں ہوا';

  @override
  String get guestAction => 'مہمان آئے ہیں؟';

  @override
  String get explore => 'تلاش کریں';

  @override
  String get orders => 'آرڈر';

  @override
  String get account => 'کھاتا';

  @override
  String get cart => 'ٹوکری';

  @override
  String get viewCart => 'ٹوکری دیکھیں';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count چیزیں',
      one: '1 چیز',
      zero: 'کوئی چیز نہیں',
    );
    return '$_temp0';
  }

  @override
  String get greeting => 'السلام علیکم';

  @override
  String get homeQuestion => 'آج گھر کے لیے کیا چاہیے؟';

  @override
  String get speakOrType => 'بولیں یا لکھیں…';

  @override
  String get voiceExample => 'مثلاً — ایک لیٹر دودھ';

  @override
  String get dailyLife => 'اپنی روزمرہ';

  @override
  String get dailyMilk => 'روز کا دودھ';

  @override
  String get dailyMilkSubtitle => 'روزانہ دودھ کا انتظام';

  @override
  String get startDailyMilk => 'روز کا دودھ شروع کریں';

  @override
  String get guestSubtitle => 'آج کی مقدار بڑھائیں';

  @override
  String get reorder => 'پھر منگوائیں';

  @override
  String get reorderSubtitle => 'پچھلا آرڈر دہرائیں';

  @override
  String get monthlyAccount => 'مہینے کا حساب';

  @override
  String get monthlyAccountSubtitle => 'بقایا دیکھیں';

  @override
  String get householdGoods => 'گھر کا سامان';

  @override
  String get seeAll => 'سب دیکھیں';

  @override
  String get addressUnavailable => 'پتہ شامل کریں';

  @override
  String get language => 'زبان';

  @override
  String get languageSubtitle => 'ایپ کی زبان منتخب کریں';
}
