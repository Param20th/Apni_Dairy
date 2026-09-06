// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Apni Dukaan';

  @override
  String get continueLabel => 'Continue';

  @override
  String get retry => 'Try again';

  @override
  String get home => 'Home';

  @override
  String get products => 'Products';

  @override
  String get myMilk => 'My milk';

  @override
  String get help => 'Help';

  @override
  String get unknownTitle => 'Page not found';

  @override
  String get unknownMessage => 'This link is not valid. Return home.';

  @override
  String get goHome => 'Go home';

  @override
  String get configurationTitle => 'App setup is incomplete';

  @override
  String get configurationMessage =>
      'Email login will work after Supabase configuration is added.';

  @override
  String get welcomeTitle => 'Milk and dairy, delivered home';

  @override
  String get welcomeBody =>
      'Set your daily milk or order whenever you need it.';

  @override
  String get start => 'Get started';

  @override
  String get speak => 'Listen';

  @override
  String get voiceOrder => 'Order by voice';

  @override
  String get emptyTitle => 'Nothing here yet';

  @override
  String get emptyMessage => 'Information will appear here when available.';

  @override
  String get errorTitle => 'Something went wrong';

  @override
  String get guestAction => 'Guests arrived?';

  @override
  String get explore => 'Explore';

  @override
  String get orders => 'Orders';

  @override
  String get account => 'Account';

  @override
  String get cart => 'Basket';

  @override
  String get viewCart => 'View basket';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'No items',
    );
    return '$_temp0';
  }

  @override
  String get greeting => 'Namaste';

  @override
  String get homeQuestion => 'What does your home need today?';

  @override
  String get speakOrType => 'Speak or type…';

  @override
  String get voiceExample => 'For example — one litre milk';

  @override
  String get dailyLife => 'Your everyday needs';

  @override
  String get dailyMilk => 'Daily milk';

  @override
  String get dailyMilkSubtitle => 'Manage your household milk routine';

  @override
  String get startDailyMilk => 'Start daily milk';

  @override
  String get guestSubtitle => 'Increase today\'s quantity';

  @override
  String get reorder => 'Order again';

  @override
  String get reorderSubtitle => 'Repeat a previous order';

  @override
  String get monthlyAccount => 'Monthly account';

  @override
  String get monthlyAccountSubtitle => 'View your balance';

  @override
  String get householdGoods => 'Household essentials';

  @override
  String get seeAll => 'See all';

  @override
  String get addressUnavailable => 'Add address';

  @override
  String get language => 'Language';

  @override
  String get languageSubtitle => 'Choose the app language';
}
