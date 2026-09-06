import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_pa.dart';
import 'app_localizations_ur.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('hi'),
    Locale('en'),
    Locale('pa'),
    Locale('ur'),
  ];

  /// No description provided for @appName.
  ///
  /// In hi, this message translates to:
  /// **'अपनी दुकान'**
  String get appName;

  /// No description provided for @continueLabel.
  ///
  /// In hi, this message translates to:
  /// **'आगे बढ़ें'**
  String get continueLabel;

  /// No description provided for @retry.
  ///
  /// In hi, this message translates to:
  /// **'दोबारा कोशिश करें'**
  String get retry;

  /// No description provided for @home.
  ///
  /// In hi, this message translates to:
  /// **'घर'**
  String get home;

  /// No description provided for @products.
  ///
  /// In hi, this message translates to:
  /// **'सामान'**
  String get products;

  /// No description provided for @myMilk.
  ///
  /// In hi, this message translates to:
  /// **'मेरा दूध'**
  String get myMilk;

  /// No description provided for @help.
  ///
  /// In hi, this message translates to:
  /// **'मदद'**
  String get help;

  /// No description provided for @unknownTitle.
  ///
  /// In hi, this message translates to:
  /// **'यह पेज नहीं मिला'**
  String get unknownTitle;

  /// No description provided for @unknownMessage.
  ///
  /// In hi, this message translates to:
  /// **'लिंक सही नहीं है। घर वापस जाएँ।'**
  String get unknownMessage;

  /// No description provided for @goHome.
  ///
  /// In hi, this message translates to:
  /// **'घर जाएँ'**
  String get goHome;

  /// No description provided for @configurationTitle.
  ///
  /// In hi, this message translates to:
  /// **'ऐप सेटअप बाकी है'**
  String get configurationTitle;

  /// No description provided for @configurationMessage.
  ///
  /// In hi, this message translates to:
  /// **'Supabase की जानकारी जोड़ने के बाद ईमेल लॉग इन चालू होगा।'**
  String get configurationMessage;

  /// No description provided for @welcomeTitle.
  ///
  /// In hi, this message translates to:
  /// **'दूध और डेयरी अब घर तक'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In hi, this message translates to:
  /// **'रोज़ का दूध सेट करें या जब ज़रूरत हो तब मंगाएँ।'**
  String get welcomeBody;

  /// No description provided for @start.
  ///
  /// In hi, this message translates to:
  /// **'शुरू करें'**
  String get start;

  /// No description provided for @speak.
  ///
  /// In hi, this message translates to:
  /// **'सुनें'**
  String get speak;

  /// No description provided for @voiceOrder.
  ///
  /// In hi, this message translates to:
  /// **'बोलकर ऑर्डर करें'**
  String get voiceOrder;

  /// No description provided for @emptyTitle.
  ///
  /// In hi, this message translates to:
  /// **'अभी यहाँ कुछ नहीं है'**
  String get emptyTitle;

  /// No description provided for @emptyMessage.
  ///
  /// In hi, this message translates to:
  /// **'जानकारी उपलब्ध होते ही यहाँ दिखाई देगी।'**
  String get emptyMessage;

  /// No description provided for @errorTitle.
  ///
  /// In hi, this message translates to:
  /// **'कुछ ठीक नहीं हुआ'**
  String get errorTitle;

  /// No description provided for @guestAction.
  ///
  /// In hi, this message translates to:
  /// **'मेहमान आ गए?'**
  String get guestAction;

  /// No description provided for @explore.
  ///
  /// In hi, this message translates to:
  /// **'खोजें'**
  String get explore;

  /// No description provided for @orders.
  ///
  /// In hi, this message translates to:
  /// **'ऑर्डर'**
  String get orders;

  /// No description provided for @account.
  ///
  /// In hi, this message translates to:
  /// **'खाता'**
  String get account;

  /// No description provided for @cart.
  ///
  /// In hi, this message translates to:
  /// **'टोकरी'**
  String get cart;

  /// No description provided for @viewCart.
  ///
  /// In hi, this message translates to:
  /// **'टोकरी देखें'**
  String get viewCart;

  /// No description provided for @itemCount.
  ///
  /// In hi, this message translates to:
  /// **'{count, plural, =0{कोई वस्तु नहीं} =1{1 वस्तु} other{{count} वस्तुएँ}}'**
  String itemCount(int count);

  /// No description provided for @greeting.
  ///
  /// In hi, this message translates to:
  /// **'नमस्ते'**
  String get greeting;

  /// No description provided for @homeQuestion.
  ///
  /// In hi, this message translates to:
  /// **'आज घर के लिए क्या चाहिए?'**
  String get homeQuestion;

  /// No description provided for @speakOrType.
  ///
  /// In hi, this message translates to:
  /// **'बोलें या लिखें…'**
  String get speakOrType;

  /// No description provided for @voiceExample.
  ///
  /// In hi, this message translates to:
  /// **'जैसे — एक लीटर दूध'**
  String get voiceExample;

  /// No description provided for @dailyLife.
  ///
  /// In hi, this message translates to:
  /// **'अपनी रोज़मर्रा'**
  String get dailyLife;

  /// No description provided for @dailyMilk.
  ///
  /// In hi, this message translates to:
  /// **'रोज़ का दूध'**
  String get dailyMilk;

  /// No description provided for @dailyMilkSubtitle.
  ///
  /// In hi, this message translates to:
  /// **'दैनिक दूध की व्यवस्था'**
  String get dailyMilkSubtitle;

  /// No description provided for @startDailyMilk.
  ///
  /// In hi, this message translates to:
  /// **'दैनिक दूध शुरू करें'**
  String get startDailyMilk;

  /// No description provided for @guestSubtitle.
  ///
  /// In hi, this message translates to:
  /// **'आज की मात्रा बढ़ाएँ'**
  String get guestSubtitle;

  /// No description provided for @reorder.
  ///
  /// In hi, this message translates to:
  /// **'फिर मंगाएँ'**
  String get reorder;

  /// No description provided for @reorderSubtitle.
  ///
  /// In hi, this message translates to:
  /// **'पिछला ऑर्डर दोहराएँ'**
  String get reorderSubtitle;

  /// No description provided for @monthlyAccount.
  ///
  /// In hi, this message translates to:
  /// **'महीने का हिसाब'**
  String get monthlyAccount;

  /// No description provided for @monthlyAccountSubtitle.
  ///
  /// In hi, this message translates to:
  /// **'बकाया देखें'**
  String get monthlyAccountSubtitle;

  /// No description provided for @householdGoods.
  ///
  /// In hi, this message translates to:
  /// **'घर का सामान'**
  String get householdGoods;

  /// No description provided for @seeAll.
  ///
  /// In hi, this message translates to:
  /// **'सभी देखें'**
  String get seeAll;

  /// No description provided for @addressUnavailable.
  ///
  /// In hi, this message translates to:
  /// **'पता जोड़ें'**
  String get addressUnavailable;

  /// No description provided for @language.
  ///
  /// In hi, this message translates to:
  /// **'भाषा'**
  String get language;

  /// No description provided for @languageSubtitle.
  ///
  /// In hi, this message translates to:
  /// **'ऐप की भाषा चुनें'**
  String get languageSubtitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi', 'pa', 'ur'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
    case 'pa':
      return AppLocalizationsPa();
    case 'ur':
      return AppLocalizationsUr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
