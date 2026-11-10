import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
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
    Locale('ar'),
    Locale('en'),
  ];

  /// Name of the admin web portal
  ///
  /// In en, this message translates to:
  /// **'Wafra Admin'**
  String get portalAppTitle;

  /// Short subtitle shown in the app shell
  ///
  /// In en, this message translates to:
  /// **'Operations portal'**
  String get portalAppTagline;

  /// Navigation label for the login page
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get portalNavLogin;

  /// Navigation label for pharmacy approvals
  ///
  /// In en, this message translates to:
  /// **'Pharmacy approvals'**
  String get portalNavApprovals;

  /// Navigation label for the pharmacy directory
  ///
  /// In en, this message translates to:
  /// **'Pharmacy directory'**
  String get portalNavDirectory;

  /// Navigation label for catalogue quality
  ///
  /// In en, this message translates to:
  /// **'Catalogue quality'**
  String get portalNavCatalogue;

  /// Navigation label for prescription status curation
  ///
  /// In en, this message translates to:
  /// **'Prescription status'**
  String get portalNavRxStatus;

  /// Navigation label for equivalence review
  ///
  /// In en, this message translates to:
  /// **'Equivalence review'**
  String get portalNavEquivalence;

  /// Navigation label for the shortage dashboard
  ///
  /// In en, this message translates to:
  /// **'Shortage dashboard'**
  String get portalNavDashboard;

  /// Navigation label for data export
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get portalNavExport;

  /// Navigation label for the audit log
  ///
  /// In en, this message translates to:
  /// **'Audit log'**
  String get portalNavAudit;

  /// Navigation label for staff and roles
  ///
  /// In en, this message translates to:
  /// **'Staff and roles'**
  String get portalNavStaff;

  /// Placeholder shown on pages that only exist in the shell
  ///
  /// In en, this message translates to:
  /// **'Not implemented yet'**
  String get portalNotImplemented;

  /// Explanation under the not-implemented placeholder
  ///
  /// In en, this message translates to:
  /// **'This page is part of the planned portal. It will be built in a later stage.'**
  String get portalNotImplementedBody;

  /// Language switcher label
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get portalLanguage;

  /// English language option
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get portalLanguageEnglish;

  /// Arabic language option
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get portalLanguageArabic;

  /// Tooltip for the navigation drawer button
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get portalMenu;

  /// Banner clarifying that the shell is not connected
  ///
  /// In en, this message translates to:
  /// **'Preview shell — no backend connection in this build.'**
  String get portalPreviewBanner;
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
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
