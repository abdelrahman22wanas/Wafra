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

  /// Application name
  ///
  /// In en, this message translates to:
  /// **'Wafra'**
  String get appTitle;

  /// Short tagline shown on onboarding and splash
  ///
  /// In en, this message translates to:
  /// **'Find your medicine nearby'**
  String get appTagline;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get commonConfirm;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @commonSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get commonSearch;

  /// No description provided for @commonClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// No description provided for @commonApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get commonApply;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @commonOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Showing saved data.'**
  String get commonOffline;

  /// No description provided for @commonUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// No description provided for @commonSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get commonSeeAll;

  /// No description provided for @commonOpenInMaps.
  ///
  /// In en, this message translates to:
  /// **'Open in Google Maps'**
  String get commonOpenInMaps;

  /// No description provided for @commonCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get commonCall;

  /// No description provided for @commonKm.
  ///
  /// In en, this message translates to:
  /// **'{distance} km'**
  String commonKm(String distance);

  /// No description provided for @statusInStock.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get statusInStock;

  /// No description provided for @statusLowStock.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get statusLowStock;

  /// No description provided for @statusOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get statusOutOfStock;

  /// No description provided for @statusUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Unconfirmed'**
  String get statusUnconfirmed;

  /// No description provided for @timeJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get timeJustNow;

  /// No description provided for @timeMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} min ago'**
  String timeMinutesAgo(int count);

  /// No description provided for @timeHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} h ago'**
  String timeHoursAgo(int count);

  /// No description provided for @timeDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} d ago'**
  String timeDaysAgo(int count);

  /// No description provided for @timeUnconfirmedHint.
  ///
  /// In en, this message translates to:
  /// **'Reported more than 24h ago'**
  String get timeUnconfirmedHint;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// No description provided for @navPharmacies.
  ///
  /// In en, this message translates to:
  /// **'Pharmacies'**
  String get navPharmacies;

  /// No description provided for @navUpdates.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get navUpdates;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @authWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Wafra'**
  String get authWelcomeTitle;

  /// No description provided for @authWelcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to find and update medicine availability.'**
  String get authWelcomeSubtitle;

  /// No description provided for @authPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get authPhoneLabel;

  /// No description provided for @authPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'01xxxxxxxxx'**
  String get authPhoneHint;

  /// No description provided for @authSendOtp.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get authSendOtp;

  /// No description provided for @authOtpTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get authOtpTitle;

  /// No description provided for @authOtpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {phone}.'**
  String authOtpSubtitle(String phone);

  /// No description provided for @authOtpLabel.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get authOtpLabel;

  /// No description provided for @authVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get authVerify;

  /// No description provided for @authResend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get authResend;

  /// No description provided for @authChooseRole.
  ///
  /// In en, this message translates to:
  /// **'Choose your role'**
  String get authChooseRole;

  /// No description provided for @authRolePatient.
  ///
  /// In en, this message translates to:
  /// **'Patient'**
  String get authRolePatient;

  /// No description provided for @authRolePharmacist.
  ///
  /// In en, this message translates to:
  /// **'Pharmacist'**
  String get authRolePharmacist;

  /// No description provided for @authLogout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get authLogout;

  /// No description provided for @authPhoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your mobile number'**
  String get authPhoneRequired;

  /// No description provided for @authInvalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Egyptian mobile number'**
  String get authInvalidPhone;

  /// No description provided for @authInvalidOtp.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code'**
  String get authInvalidOtp;

  /// No description provided for @authOtpSent.
  ///
  /// In en, this message translates to:
  /// **'Code sent. For development use 123456.'**
  String get authOtpSent;

  /// No description provided for @authVerificationPending.
  ///
  /// In en, this message translates to:
  /// **'Verification pending review'**
  String get authVerificationPending;

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search medicines'**
  String get searchTitle;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Medicine name or active ingredient'**
  String get searchHint;

  /// No description provided for @searchRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get searchRecent;

  /// No description provided for @searchClearRecent.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get searchClearRecent;

  /// No description provided for @searchNoRecent.
  ///
  /// In en, this message translates to:
  /// **'No recent searches yet'**
  String get searchNoRecent;

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No medicines matched'**
  String get searchNoResults;

  /// No description provided for @searchNoResultsHint.
  ///
  /// In en, this message translates to:
  /// **'Try the active ingredient or check the spelling.'**
  String get searchNoResultsHint;

  /// No description provided for @searchFilterInStock.
  ///
  /// In en, this message translates to:
  /// **'Available only'**
  String get searchFilterInStock;

  /// No description provided for @searchFilterOpenNow.
  ///
  /// In en, this message translates to:
  /// **'Open now'**
  String get searchFilterOpenNow;

  /// No description provided for @medicineDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Medicine details'**
  String get medicineDetailsTitle;

  /// No description provided for @medicineActiveIngredient.
  ///
  /// In en, this message translates to:
  /// **'Active ingredient'**
  String get medicineActiveIngredient;

  /// No description provided for @medicineStrength.
  ///
  /// In en, this message translates to:
  /// **'Strength'**
  String get medicineStrength;

  /// No description provided for @medicineForm.
  ///
  /// In en, this message translates to:
  /// **'Form'**
  String get medicineForm;

  /// No description provided for @medicinePrescriptionOnly.
  ///
  /// In en, this message translates to:
  /// **'Prescription only'**
  String get medicinePrescriptionOnly;

  /// No description provided for @medicineRxUnknown.
  ///
  /// In en, this message translates to:
  /// **'Ask your pharmacist'**
  String get medicineRxUnknown;

  /// No description provided for @medicineDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get medicineDescription;

  /// No description provided for @medicineAvailableAt.
  ///
  /// In en, this message translates to:
  /// **'Available at'**
  String get medicineAvailableAt;

  /// No description provided for @medicineStockCount.
  ///
  /// In en, this message translates to:
  /// **'Available at {count} pharmacies'**
  String medicineStockCount(int count);

  /// No description provided for @medicineNoPharmacies.
  ///
  /// In en, this message translates to:
  /// **'No pharmacy has reported this medicine yet.'**
  String get medicineNoPharmacies;

  /// No description provided for @medicineAlternatives.
  ///
  /// In en, this message translates to:
  /// **'Alternatives'**
  String get medicineAlternatives;

  /// No description provided for @medicineAlternativesHint.
  ///
  /// In en, this message translates to:
  /// **'Equivalents share an active ingredient with this product; both must have a known strength and dosage form. A product with an unknown strength or form is never shown as an alternative. Always check with your doctor or pharmacist.'**
  String get medicineAlternativesHint;

  /// No description provided for @medicineAlternativesNone.
  ///
  /// In en, this message translates to:
  /// **'No equivalent with this active ingredient is available nearby.'**
  String get medicineAlternativesNone;

  /// No description provided for @medicineEquivalentsUnparsed.
  ///
  /// In en, this message translates to:
  /// **'Equivalents can\'t be shown because this product\'s strength or dosage form isn\'t known.'**
  String get medicineEquivalentsUnparsed;

  /// No description provided for @medicineAskToVerify.
  ///
  /// In en, this message translates to:
  /// **'Always confirm with your doctor or pharmacist before use.'**
  String get medicineAskToVerify;

  /// No description provided for @formTablet.
  ///
  /// In en, this message translates to:
  /// **'Tablet'**
  String get formTablet;

  /// No description provided for @formCapsule.
  ///
  /// In en, this message translates to:
  /// **'Capsule'**
  String get formCapsule;

  /// No description provided for @formSyrup.
  ///
  /// In en, this message translates to:
  /// **'Syrup'**
  String get formSyrup;

  /// No description provided for @formInjection.
  ///
  /// In en, this message translates to:
  /// **'Injection'**
  String get formInjection;

  /// No description provided for @formCream.
  ///
  /// In en, this message translates to:
  /// **'Cream'**
  String get formCream;

  /// No description provided for @formDrops.
  ///
  /// In en, this message translates to:
  /// **'Drops'**
  String get formDrops;

  /// No description provided for @formInhaler.
  ///
  /// In en, this message translates to:
  /// **'Inhaler'**
  String get formInhaler;

  /// No description provided for @formOintment.
  ///
  /// In en, this message translates to:
  /// **'Ointment'**
  String get formOintment;

  /// No description provided for @formSuppository.
  ///
  /// In en, this message translates to:
  /// **'Suppository'**
  String get formSuppository;

  /// No description provided for @formSachet.
  ///
  /// In en, this message translates to:
  /// **'Sachet'**
  String get formSachet;

  /// No description provided for @pharmaciesTitle.
  ///
  /// In en, this message translates to:
  /// **'Pharmacies'**
  String get pharmaciesTitle;

  /// No description provided for @pharmaciesNearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby pharmacies'**
  String get pharmaciesNearby;

  /// No description provided for @pharmacyOpenNow.
  ///
  /// In en, this message translates to:
  /// **'Open now'**
  String get pharmacyOpenNow;

  /// No description provided for @pharmacyClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get pharmacyClosed;

  /// No description provided for @pharmacyOpenUntil.
  ///
  /// In en, this message translates to:
  /// **'Open until {time}'**
  String pharmacyOpenUntil(String time);

  /// No description provided for @pharmacyOpensAt.
  ///
  /// In en, this message translates to:
  /// **'Opens at {time}'**
  String pharmacyOpensAt(String time);

  /// No description provided for @pharmacyReliability.
  ///
  /// In en, this message translates to:
  /// **'Reliability {percent}%'**
  String pharmacyReliability(int percent);

  /// No description provided for @pharmacyNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get pharmacyNew;

  /// No description provided for @pharmacyDirections.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get pharmacyDirections;

  /// No description provided for @pharmacyLastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated {relative}'**
  String pharmacyLastUpdated(String relative);

  /// No description provided for @stockUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Update stock'**
  String get stockUpdateTitle;

  /// No description provided for @stockUpdatePrompt.
  ///
  /// In en, this message translates to:
  /// **'What is the current status?'**
  String get stockUpdatePrompt;

  /// No description provided for @stockUpdateInStock.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get stockUpdateInStock;

  /// No description provided for @stockUpdateLowStock.
  ///
  /// In en, this message translates to:
  /// **'Few left'**
  String get stockUpdateLowStock;

  /// No description provided for @stockUpdateOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get stockUpdateOutOfStock;

  /// No description provided for @stockUpdateSubmitting.
  ///
  /// In en, this message translates to:
  /// **'Submitting…'**
  String get stockUpdateSubmitting;

  /// No description provided for @stockUpdateSuccess.
  ///
  /// In en, this message translates to:
  /// **'Thanks! Your update is live.'**
  String get stockUpdateSuccess;

  /// No description provided for @updatesSelectPharmacy.
  ///
  /// In en, this message translates to:
  /// **'Select your pharmacy'**
  String get updatesSelectPharmacy;

  /// No description provided for @updatesSelectMedicine.
  ///
  /// In en, this message translates to:
  /// **'Select a medicine'**
  String get updatesSelectMedicine;

  /// No description provided for @updatesNoCurrentReport.
  ///
  /// In en, this message translates to:
  /// **'No report yet for this medicine.'**
  String get updatesNoCurrentReport;

  /// No description provided for @stockUpdateStaleNotice.
  ///
  /// In en, this message translates to:
  /// **'A newer update already exists; the older one was dropped.'**
  String get stockUpdateStaleNotice;

  /// No description provided for @twoTapInstruction.
  ///
  /// In en, this message translates to:
  /// **'Tap the same option again to confirm'**
  String get twoTapInstruction;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get profileName;

  /// No description provided for @profileLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get profileLanguage;

  /// No description provided for @profileTheme.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get profileTheme;

  /// No description provided for @profileSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {phone}'**
  String profileSignedInAs(String phone);

  /// No description provided for @themeModeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeModeSystem;

  /// No description provided for @themeModeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeModeLight;

  /// No description provided for @themeModeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeModeDark;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @profileNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get profileNotifications;

  /// No description provided for @profileAbout.
  ///
  /// In en, this message translates to:
  /// **'About Wafra'**
  String get profileAbout;

  /// No description provided for @profileContributions.
  ///
  /// In en, this message translates to:
  /// **'Contributions'**
  String get profileContributions;

  /// No description provided for @profileMyReports.
  ///
  /// In en, this message translates to:
  /// **'My stock reports'**
  String get profileMyReports;

  /// No description provided for @profileGuest.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get profileGuest;

  /// No description provided for @profileLogin.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get profileLogin;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String aboutVersion(String version);

  /// No description provided for @aboutMockNotice.
  ///
  /// In en, this message translates to:
  /// **'Phase 1 uses clearly labelled mock data (city: Kafr Az-Zayyat).'**
  String get aboutMockNotice;

  /// No description provided for @medicalNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Medical notice'**
  String get medicalNoticeTitle;

  /// No description provided for @medicalNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'Wafra only helps you locate stock. It is not medical advice and never replaces a doctor or pharmacist.'**
  String get medicalNoticeBody;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No internet connection.'**
  String get errorNetwork;

  /// No description provided for @errorTimeout.
  ///
  /// In en, this message translates to:
  /// **'The request timed out. Please try again.'**
  String get errorTimeout;

  /// No description provided for @errorUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Please sign in again.'**
  String get errorUnauthorized;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'We could not find what you asked for.'**
  String get errorNotFound;

  /// No description provided for @errorServer.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on our side.'**
  String get errorServer;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get errorUnknown;

  /// No description provided for @errorValidation.
  ///
  /// In en, this message translates to:
  /// **'Please check your input.'**
  String get errorValidation;

  /// No description provided for @comingSoonTitle.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoonTitle;

  /// No description provided for @comingSoonBody.
  ///
  /// In en, this message translates to:
  /// **'This section is part of a later Phase 1 step.'**
  String get comingSoonBody;

  /// No description provided for @onboardingTitle1.
  ///
  /// In en, this message translates to:
  /// **'Find medicines near you'**
  String get onboardingTitle1;

  /// No description provided for @onboardingBody1.
  ///
  /// In en, this message translates to:
  /// **'Search any medicine and see which pharmacies around Kafr Az-Zayyat have it.'**
  String get onboardingBody1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In en, this message translates to:
  /// **'Know it is in stock'**
  String get onboardingTitle2;

  /// No description provided for @onboardingBody2.
  ///
  /// In en, this message translates to:
  /// **'Pharmacists keep availability up to date, so you know before you go.'**
  String get onboardingBody2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In en, this message translates to:
  /// **'A safe alternative'**
  String get onboardingTitle3;

  /// No description provided for @onboardingBody3.
  ///
  /// In en, this message translates to:
  /// **'When something is out of stock, Wafra only suggests equivalents with the same active ingredient, strength and form.'**
  String get onboardingBody3;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingGetStarted;

  /// No description provided for @authOtpDevHint.
  ///
  /// In en, this message translates to:
  /// **'Development build: use code 123456.'**
  String get authOtpDevHint;

  /// No description provided for @authPrivacyPrefix.
  ///
  /// In en, this message translates to:
  /// **'By continuing you agree to the'**
  String get authPrivacyPrefix;

  /// No description provided for @authPrivacyLink.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get authPrivacyLink;

  /// No description provided for @authWrongOtp.
  ///
  /// In en, this message translates to:
  /// **'That code is not correct. Try again.'**
  String get authWrongOtp;

  /// No description provided for @authOtpResent.
  ///
  /// In en, this message translates to:
  /// **'A new code was sent.'**
  String get authOtpResent;

  /// No description provided for @authChangeNumber.
  ///
  /// In en, this message translates to:
  /// **'Change number'**
  String get authChangeNumber;

  /// No description provided for @authResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds}s'**
  String authResendIn(int seconds);

  /// No description provided for @authSignOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get authSignOut;

  /// No description provided for @roleTitle.
  ///
  /// In en, this message translates to:
  /// **'How will you use Wafra?'**
  String get roleTitle;

  /// No description provided for @roleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the account type that fits you. Each account has one role.'**
  String get roleSubtitle;

  /// No description provided for @rolePatientTitle.
  ///
  /// In en, this message translates to:
  /// **'I am looking for a medicine'**
  String get rolePatientTitle;

  /// No description provided for @rolePatientDescription.
  ///
  /// In en, this message translates to:
  /// **'Search what is available in pharmacies around you.'**
  String get rolePatientDescription;

  /// No description provided for @rolePharmacistTitle.
  ///
  /// In en, this message translates to:
  /// **'I work at a pharmacy'**
  String get rolePharmacistTitle;

  /// No description provided for @rolePharmacistDescription.
  ///
  /// In en, this message translates to:
  /// **'Keep your pharmacy\'s stock status up to date for patients.'**
  String get rolePharmacistDescription;

  /// No description provided for @verificationPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Verification pending'**
  String get verificationPendingTitle;

  /// No description provided for @verificationPendingBody.
  ///
  /// In en, this message translates to:
  /// **'Thanks for registering your pharmacy. An administrator will verify your licence before your updates go live.'**
  String get verificationPendingBody;

  /// No description provided for @verificationStep1.
  ///
  /// In en, this message translates to:
  /// **'We received your pharmacy details.'**
  String get verificationStep1;

  /// No description provided for @verificationStep2.
  ///
  /// In en, this message translates to:
  /// **'An operator checks your licence, usually within one working day.'**
  String get verificationStep2;

  /// No description provided for @verificationStep3.
  ///
  /// In en, this message translates to:
  /// **'Once verified, you can publish stock updates.'**
  String get verificationStep3;

  /// No description provided for @verificationSimulateDev.
  ///
  /// In en, this message translates to:
  /// **'Simulate approval (dev)'**
  String get verificationSimulateDev;

  /// No description provided for @profileDataAndPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Data and privacy'**
  String get profileDataAndPrivacy;

  /// No description provided for @profileDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get profileDeleteAccount;

  /// No description provided for @profileDeleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account?'**
  String get profileDeleteAccountTitle;

  /// No description provided for @profileDeleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'This clears your session and all local data on this device. Server-side deletion is not available in Phase 1.'**
  String get profileDeleteAccountBody;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonDirections.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get commonDirections;

  /// No description provided for @freshnessConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed {relative}'**
  String freshnessConfirmed(Object relative);

  /// No description provided for @altSameIngredient.
  ///
  /// In en, this message translates to:
  /// **'Same ingredient'**
  String get altSameIngredient;

  /// No description provided for @medicineInStockAtPharmacies.
  ///
  /// In en, this message translates to:
  /// **'In stock at {count} pharmacies'**
  String medicineInStockAtPharmacies(Object count);

  /// No description provided for @medicineFind.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get medicineFind;

  /// No description provided for @homeCommonMedicines.
  ///
  /// In en, this message translates to:
  /// **'Common medications'**
  String get homeCommonMedicines;

  /// No description provided for @homeSafetyHint.
  ///
  /// In en, this message translates to:
  /// **'Stock status is reported by nearby pharmacies. Confirm availability with the pharmacy before you go.'**
  String get homeSafetyHint;

  /// No description provided for @searchByIngredient.
  ///
  /// In en, this message translates to:
  /// **'Search by active ingredient'**
  String get searchByIngredient;

  /// No description provided for @searchSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get searchSuggestions;

  /// No description provided for @searchNoReport.
  ///
  /// In en, this message translates to:
  /// **'No report yet'**
  String get searchNoReport;

  /// No description provided for @searchBarcodeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Scan a barcode'**
  String get searchBarcodeTooltip;

  /// No description provided for @filterInStock.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get filterInStock;

  /// No description provided for @filterNearest.
  ///
  /// In en, this message translates to:
  /// **'Nearest'**
  String get filterNearest;

  /// No description provided for @filterOpenNow.
  ///
  /// In en, this message translates to:
  /// **'Open now'**
  String get filterOpenNow;

  /// No description provided for @sectionNearestWithStock.
  ///
  /// In en, this message translates to:
  /// **'Nearest with stock'**
  String get sectionNearestWithStock;

  /// No description provided for @sectionUnconfirmedReports.
  ///
  /// In en, this message translates to:
  /// **'Unconfirmed reports'**
  String get sectionUnconfirmedReports;

  /// No description provided for @sectionUnconfirmedHint.
  ///
  /// In en, this message translates to:
  /// **'Older than 24 hours. Confirm before you go.'**
  String get sectionUnconfirmedHint;

  /// No description provided for @statusNeedsCheck.
  ///
  /// In en, this message translates to:
  /// **'Needs check'**
  String get statusNeedsCheck;

  /// No description provided for @sectionNeedsCheckReports.
  ///
  /// In en, this message translates to:
  /// **'Reports needing a check'**
  String get sectionNeedsCheckReports;

  /// No description provided for @sectionNeedsCheckHint.
  ///
  /// In en, this message translates to:
  /// **'A patient flagged this. Confirm before you go.'**
  String get sectionNeedsCheckHint;

  /// No description provided for @medicineInStockAtPharmaciesNeedsCheck.
  ///
  /// In en, this message translates to:
  /// **'In stock at {count} pharmacies ({needsCheck} need a check)'**
  String medicineInStockAtPharmaciesNeedsCheck(int count, int needsCheck);

  /// No description provided for @medicineNeedsCheckCount.
  ///
  /// In en, this message translates to:
  /// **'{count} need a check'**
  String medicineNeedsCheckCount(int count);

  /// No description provided for @pharmacyInStockHere.
  ///
  /// In en, this message translates to:
  /// **'In stock here'**
  String get pharmacyInStockHere;

  /// No description provided for @pharmacyInStockHereEmpty.
  ///
  /// In en, this message translates to:
  /// **'No medicines are confirmed in stock here yet.'**
  String get pharmacyInStockHereEmpty;

  /// No description provided for @searchViewList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get searchViewList;

  /// No description provided for @searchViewMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get searchViewMap;

  /// No description provided for @searchViewMapNote.
  ///
  /// In en, this message translates to:
  /// **'The interactive map opens in Google Maps.'**
  String get searchViewMapNote;

  /// No description provided for @medicineReferencePrice.
  ///
  /// In en, this message translates to:
  /// **'Reference price'**
  String get medicineReferencePrice;

  /// No description provided for @medicineReferencePriceCaption.
  ///
  /// In en, this message translates to:
  /// **'Reference price only. Prices may have changed.'**
  String get medicineReferencePriceCaption;

  /// No description provided for @medicineNotAvailableNearby.
  ///
  /// In en, this message translates to:
  /// **'Not available nearby.'**
  String get medicineNotAvailableNearby;

  /// No description provided for @medicineOutSummaryInStock.
  ///
  /// In en, this message translates to:
  /// **'{count} equivalents are in stock.'**
  String medicineOutSummaryInStock(Object count);

  /// No description provided for @medicineSetRestockAlert.
  ///
  /// In en, this message translates to:
  /// **'Set restock alert'**
  String get medicineSetRestockAlert;

  /// No description provided for @medicineAlertMeWhenBack.
  ///
  /// In en, this message translates to:
  /// **'Alert me when back'**
  String get medicineAlertMeWhenBack;

  /// No description provided for @restockAlertSet.
  ///
  /// In en, this message translates to:
  /// **'We will alert you when this medicine is back in stock.'**
  String get restockAlertSet;

  /// No description provided for @restockAlertCleared.
  ///
  /// In en, this message translates to:
  /// **'Restock alert cancelled.'**
  String get restockAlertCleared;

  /// No description provided for @medicineEquivalentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Equivalents'**
  String get medicineEquivalentsTitle;

  /// No description provided for @medicineDataAndSources.
  ///
  /// In en, this message translates to:
  /// **'Data and sources'**
  String get medicineDataAndSources;

  /// No description provided for @aboutDataTitle.
  ///
  /// In en, this message translates to:
  /// **'What you see'**
  String get aboutDataTitle;

  /// No description provided for @aboutDataDescription.
  ///
  /// In en, this message translates to:
  /// **'Pharmacist-confirmed reports are listed first. Reports older than 24 hours are marked Unconfirmed.'**
  String get aboutDataDescription;

  /// No description provided for @aboutDatasetCredit.
  ///
  /// In en, this message translates to:
  /// **'Drug data: Egyptian drug database (CC0).'**
  String get aboutDatasetCredit;

  /// No description provided for @aboutDatasetUpdated.
  ///
  /// In en, this message translates to:
  /// **'Dataset updated: {date}'**
  String aboutDatasetUpdated(String date);

  /// No description provided for @aboutDatasetSource.
  ///
  /// In en, this message translates to:
  /// **'View the dataset source'**
  String get aboutDatasetSource;

  /// No description provided for @aboutDatasetDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Reference prices shown for information only and may have changed. Confirm with your pharmacist and the EDA.'**
  String get aboutDatasetDisclaimer;

  /// No description provided for @pharmacyDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy details'**
  String get pharmacyDetailsTitle;

  /// No description provided for @pharmacyReportWrongStock.
  ///
  /// In en, this message translates to:
  /// **'Report wrong stock'**
  String get pharmacyReportWrongStock;

  /// No description provided for @pharmacyFindMedicineHere.
  ///
  /// In en, this message translates to:
  /// **'Find a medicine here'**
  String get pharmacyFindMedicineHere;

  /// No description provided for @pharmacyFindMedicineHint.
  ///
  /// In en, this message translates to:
  /// **'Search a medicine name'**
  String get pharmacyFindMedicineHint;

  /// No description provided for @pharmacyFindMedicinePrompt.
  ///
  /// In en, this message translates to:
  /// **'Search for a medicine to see its reported stock here, or to correct it.'**
  String get pharmacyFindMedicinePrompt;

  /// No description provided for @pharmacyNoMedicinesFound.
  ///
  /// In en, this message translates to:
  /// **'No medicines matched'**
  String get pharmacyNoMedicinesFound;

  /// No description provided for @reportSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Report wrong stock'**
  String get reportSheetTitle;

  /// No description provided for @reportSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us the real stock of {medicine} at {pharmacy}.'**
  String reportSheetSubtitle(String medicine, String pharmacy);

  /// No description provided for @reportSheetStatusPrompt.
  ///
  /// In en, this message translates to:
  /// **'Current status'**
  String get reportSheetStatusPrompt;

  /// No description provided for @reportSheetNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get reportSheetNoteLabel;

  /// No description provided for @reportSheetNoteHint.
  ///
  /// In en, this message translates to:
  /// **'For example: asked the pharmacist today.'**
  String get reportSheetNoteHint;

  /// No description provided for @reportSheetSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit report'**
  String get reportSheetSubmit;

  /// No description provided for @reportSheetSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Thanks! Your report helps update the stock.'**
  String get reportSheetSubmitted;

  /// No description provided for @reportSheetPatientNotice.
  ///
  /// In en, this message translates to:
  /// **'Your report is shown as a patient report and reviewed by pharmacies.'**
  String get reportSheetPatientNotice;

  /// No description provided for @reportSheetReasonPrompt.
  ///
  /// In en, this message translates to:
  /// **'What did you find?'**
  String get reportSheetReasonPrompt;

  /// No description provided for @reportReasonNotThere.
  ///
  /// In en, this message translates to:
  /// **'Not there'**
  String get reportReasonNotThere;

  /// No description provided for @reportReasonWrongItem.
  ///
  /// In en, this message translates to:
  /// **'Wrong item'**
  String get reportReasonWrongItem;

  /// No description provided for @reportReasonClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get reportReasonClosed;

  /// No description provided for @reportSheetPrivacyHint.
  ///
  /// In en, this message translates to:
  /// **'Do not include personal information.'**
  String get reportSheetPrivacyHint;

  /// No description provided for @reportSheetThanksTitle.
  ///
  /// In en, this message translates to:
  /// **'Thanks for the heads-up'**
  String get reportSheetThanksTitle;

  /// No description provided for @reportSheetThanksBody.
  ///
  /// In en, this message translates to:
  /// **'We will ask the pharmacy to confirm the stock.'**
  String get reportSheetThanksBody;

  /// No description provided for @reportSheetLimitReached.
  ///
  /// In en, this message translates to:
  /// **'You already reported this today. Try again tomorrow.'**
  String get reportSheetLimitReached;

  /// No description provided for @navAlerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get navAlerts;

  /// No description provided for @alertsPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Stay in the loop'**
  String get alertsPermissionTitle;

  /// No description provided for @alertsPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'We only notify you about medicines you follow.'**
  String get alertsPermissionBody;

  /// No description provided for @alertsPermissionAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get alertsPermissionAllow;

  /// No description provided for @alertsPermissionNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get alertsPermissionNotNow;

  /// No description provided for @alertsPermissionDeniedHint.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off. You will still see new alerts here in this tab.'**
  String get alertsPermissionDeniedHint;

  /// No description provided for @alertsPermissionEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable notifications'**
  String get alertsPermissionEnable;

  /// No description provided for @alertsFollowingTitle.
  ///
  /// In en, this message translates to:
  /// **'Medicines you follow'**
  String get alertsFollowingTitle;

  /// No description provided for @alertsSheetBody.
  ///
  /// In en, this message translates to:
  /// **'We will alert you when this medicine is available at a pharmacy near you.'**
  String get alertsSheetBody;

  /// No description provided for @alertsRadiusLabel.
  ///
  /// In en, this message translates to:
  /// **'Alert radius'**
  String get alertsRadiusLabel;

  /// No description provided for @alertsRadiusKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String alertsRadiusKm(String km);

  /// No description provided for @alertsRadiusSummary.
  ///
  /// In en, this message translates to:
  /// **'Within {radius}'**
  String alertsRadiusSummary(String radius);

  /// No description provided for @alertsMockLimitation.
  ///
  /// In en, this message translates to:
  /// **'In this pilot, alerts only work for stock changes recorded on this device.'**
  String get alertsMockLimitation;

  /// No description provided for @alertsFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get alertsFollow;

  /// No description provided for @alertsUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get alertsUpdate;

  /// No description provided for @alertsUnfollow.
  ///
  /// In en, this message translates to:
  /// **'Unfollow'**
  String get alertsUnfollow;

  /// No description provided for @alertsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get alertsEdit;

  /// No description provided for @alertsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get alertsDelete;

  /// No description provided for @alertsRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed {name} from your alerts.'**
  String alertsRemoved(String name);

  /// No description provided for @alertsRecentTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent alerts'**
  String get alertsRecentTitle;

  /// No description provided for @alertsClearRecent.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get alertsClearRecent;

  /// No description provided for @alertsRecentEmpty.
  ///
  /// In en, this message translates to:
  /// **'No alerts yet. They will appear here.'**
  String get alertsRecentEmpty;

  /// No description provided for @alertsAlert.
  ///
  /// In en, this message translates to:
  /// **'{medicine} is now available at {pharmacy}.'**
  String alertsAlert(String medicine, String pharmacy);

  /// No description provided for @alertsNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Back in stock'**
  String get alertsNotificationTitle;

  /// No description provided for @alertsDevRecheck.
  ///
  /// In en, this message translates to:
  /// **'Check now (dev)'**
  String get alertsDevRecheck;

  /// No description provided for @alertsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No medicines followed yet'**
  String get alertsEmptyTitle;

  /// No description provided for @alertsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Follow a medicine to be alerted when it is back in stock nearby.'**
  String get alertsEmptyBody;

  /// No description provided for @alertsFindMedicine.
  ///
  /// In en, this message translates to:
  /// **'Find a medicine'**
  String get alertsFindMedicine;

  /// No description provided for @savedTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedTitle;

  /// No description provided for @savedSegmentMedicines.
  ///
  /// In en, this message translates to:
  /// **'Medicines'**
  String get savedSegmentMedicines;

  /// No description provided for @savedSegmentPharmacies.
  ///
  /// In en, this message translates to:
  /// **'Pharmacies'**
  String get savedSegmentPharmacies;

  /// No description provided for @savedEmptyMedicines.
  ///
  /// In en, this message translates to:
  /// **'No saved medicines'**
  String get savedEmptyMedicines;

  /// No description provided for @savedEmptyPharmacies.
  ///
  /// In en, this message translates to:
  /// **'No saved pharmacies'**
  String get savedEmptyPharmacies;

  /// No description provided for @savedEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on a medicine or pharmacy to save it here.'**
  String get savedEmptyHint;

  /// No description provided for @savedAdd.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get savedAdd;

  /// No description provided for @savedRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from saved'**
  String get savedRemove;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get profileSaved;

  /// No description provided for @profileBarcodeLinks.
  ///
  /// In en, this message translates to:
  /// **'My barcode links'**
  String get profileBarcodeLinks;

  /// No description provided for @barcodeScanHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the barcode on the box.'**
  String get barcodeScanHint;

  /// No description provided for @barcodeTorchOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on the light'**
  String get barcodeTorchOn;

  /// No description provided for @barcodeTorchOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off the light'**
  String get barcodeTorchOff;

  /// No description provided for @barcodeClose.
  ///
  /// In en, this message translates to:
  /// **'Close the scanner'**
  String get barcodeClose;

  /// No description provided for @barcodeFoundAnnounce.
  ///
  /// In en, this message translates to:
  /// **'Barcode found'**
  String get barcodeFoundAnnounce;

  /// No description provided for @barcodeNotRecognisedAnnounce.
  ///
  /// In en, this message translates to:
  /// **'Barcode not recognised'**
  String get barcodeNotRecognisedAnnounce;

  /// No description provided for @barcodePermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Use the camera to scan'**
  String get barcodePermissionTitle;

  /// No description provided for @barcodePermissionBody.
  ///
  /// In en, this message translates to:
  /// **'The camera is used only to read barcodes. Nothing is saved or uploaded.'**
  String get barcodePermissionBody;

  /// No description provided for @barcodePermissionDeniedHint.
  ///
  /// In en, this message translates to:
  /// **'Camera access is off. Turn it on in your phone settings to scan, or type the barcode below.'**
  String get barcodePermissionDeniedHint;

  /// No description provided for @barcodePermissionAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow camera'**
  String get barcodePermissionAllow;

  /// No description provided for @barcodePermissionEnable.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get barcodePermissionEnable;

  /// No description provided for @barcodeCameraErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera isn\'t available'**
  String get barcodeCameraErrorTitle;

  /// No description provided for @barcodeCameraErrorBody.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t start the camera. Type the barcode below instead.'**
  String get barcodeCameraErrorBody;

  /// No description provided for @barcodeManualLabel.
  ///
  /// In en, this message translates to:
  /// **'Enter the barcode'**
  String get barcodeManualLabel;

  /// No description provided for @barcodeManualPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'8 to 14 digits'**
  String get barcodeManualPlaceholder;

  /// No description provided for @barcodeManualHint.
  ///
  /// In en, this message translates to:
  /// **'You can always type the number printed under the barcode.'**
  String get barcodeManualHint;

  /// No description provided for @barcodeManualSubmit.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get barcodeManualSubmit;

  /// No description provided for @barcodeManualInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter 8 to 14 digits.'**
  String get barcodeManualInvalid;

  /// No description provided for @barcodeUnknownTitle.
  ///
  /// In en, this message translates to:
  /// **'Barcode not recognised.'**
  String get barcodeUnknownTitle;

  /// No description provided for @barcodeUnknownBody.
  ///
  /// In en, this message translates to:
  /// **'This barcode isn\'t linked to a medicine yet. Search by name, or link it to a medicine yourself.'**
  String get barcodeUnknownBody;

  /// No description provided for @barcodeSearchByName.
  ///
  /// In en, this message translates to:
  /// **'Search by name'**
  String get barcodeSearchByName;

  /// No description provided for @barcodeLinkAction.
  ///
  /// In en, this message translates to:
  /// **'Link this barcode to a medicine'**
  String get barcodeLinkAction;

  /// No description provided for @barcodeLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Link this barcode'**
  String get barcodeLinkTitle;

  /// No description provided for @barcodeLinkSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for the medicine printed on the box'**
  String get barcodeLinkSearchHint;

  /// No description provided for @barcodeConfirmNotice.
  ///
  /// In en, this message translates to:
  /// **'Make sure this matches the box. Your link is saved on this device only.'**
  String get barcodeConfirmNotice;

  /// No description provided for @barcodeLinkReplaces.
  ///
  /// In en, this message translates to:
  /// **'This will replace the current link to {medicine}.'**
  String barcodeLinkReplaces(String medicine);

  /// No description provided for @barcodeSaveLink.
  ///
  /// In en, this message translates to:
  /// **'Save link'**
  String get barcodeSaveLink;

  /// No description provided for @barcodeLinkChange.
  ///
  /// In en, this message translates to:
  /// **'Choose another medicine'**
  String get barcodeLinkChange;

  /// No description provided for @barcodeLinkSaved.
  ///
  /// In en, this message translates to:
  /// **'Linked to {medicine}.'**
  String barcodeLinkSaved(String medicine);

  /// No description provided for @barcodePackSize.
  ///
  /// In en, this message translates to:
  /// **'Pack size'**
  String get barcodePackSize;

  /// No description provided for @barcodePersonalNote.
  ///
  /// In en, this message translates to:
  /// **'These links are personal and saved only on this device. They are not verified by a pharmacy.'**
  String get barcodePersonalNote;

  /// No description provided for @barcodeLinksTitle.
  ///
  /// In en, this message translates to:
  /// **'Barcode links'**
  String get barcodeLinksTitle;

  /// No description provided for @barcodeLinksEmpty.
  ///
  /// In en, this message translates to:
  /// **'No barcode links yet'**
  String get barcodeLinksEmpty;

  /// No description provided for @barcodeLinksEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Scan a barcode, then link it to a medicine to find it faster next time.'**
  String get barcodeLinksEmptyHint;

  /// No description provided for @barcodeLinkRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove link'**
  String get barcodeLinkRemove;

  /// No description provided for @barcodeLinkRemoved.
  ///
  /// In en, this message translates to:
  /// **'Link removed.'**
  String get barcodeLinkRemoved;

  /// No description provided for @barcodeLinkedByYou.
  ///
  /// In en, this message translates to:
  /// **'Linked by you'**
  String get barcodeLinkedByYou;

  /// No description provided for @portalMyPharmacy.
  ///
  /// In en, this message translates to:
  /// **'My pharmacy'**
  String get portalMyPharmacy;

  /// No description provided for @portalNoPharmacyTitle.
  ///
  /// In en, this message translates to:
  /// **'No pharmacy linked'**
  String get portalNoPharmacyTitle;

  /// No description provided for @portalNoPharmacyBody.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t match your account to a pharmacy. Sign in again or contact support.'**
  String get portalNoPharmacyBody;

  /// No description provided for @portalStockSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search a medicine to update'**
  String get portalStockSearchHint;

  /// No description provided for @portalOfflineBanner.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Updates are saved and sent when you\'re back online.'**
  String get portalOfflineBanner;

  /// No description provided for @portalPendingSync.
  ///
  /// In en, this message translates to:
  /// **'Waiting to sync'**
  String get portalPendingSync;

  /// No description provided for @portalConfirmCorrect.
  ///
  /// In en, this message translates to:
  /// **'Confirm still correct'**
  String get portalConfirmCorrect;

  /// No description provided for @portalConfirmedStill.
  ///
  /// In en, this message translates to:
  /// **'Marked as still correct.'**
  String get portalConfirmedStill;

  /// No description provided for @portalUpdatedTo.
  ///
  /// In en, this message translates to:
  /// **'Updated to {status}.'**
  String portalUpdatedTo(String status);

  /// No description provided for @portalSameStatus.
  ///
  /// In en, this message translates to:
  /// **'Already set to that status.'**
  String get portalSameStatus;

  /// No description provided for @portalUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the update. Please try again.'**
  String get portalUpdateFailed;

  /// No description provided for @portalOlderDropped.
  ///
  /// In en, this message translates to:
  /// **'An older update wasn\'t sent because a newer one replaced it.'**
  String get portalOlderDropped;

  /// No description provided for @portalSynced.
  ///
  /// In en, this message translates to:
  /// **'Updates sent.'**
  String get portalSynced;

  /// No description provided for @portalSimulateOffline.
  ///
  /// In en, this message translates to:
  /// **'Simulate offline (dev)'**
  String get portalSimulateOffline;

  /// No description provided for @portalOpenReports.
  ///
  /// In en, this message translates to:
  /// **'Needs check'**
  String get portalOpenReports;

  /// No description provided for @portalOpenHours.
  ///
  /// In en, this message translates to:
  /// **'Opening hours'**
  String get portalOpenHours;

  /// No description provided for @portalUpdatedRecently.
  ///
  /// In en, this message translates to:
  /// **'Updated recently'**
  String get portalUpdatedRecently;

  /// No description provided for @portalNoRecentItems.
  ///
  /// In en, this message translates to:
  /// **'No recent items yet.'**
  String get portalNoRecentItems;

  /// No description provided for @portalNoUpdatesYet.
  ///
  /// In en, this message translates to:
  /// **'No updates yet today.'**
  String get portalNoUpdatesYet;

  /// No description provided for @portalReportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Needs check'**
  String get portalReportsTitle;

  /// No description provided for @portalReportsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No open reports'**
  String get portalReportsEmptyTitle;

  /// No description provided for @portalReportsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Reports from patients will appear here.'**
  String get portalReportsEmptyBody;

  /// No description provided for @portalReportsOnlyHere.
  ///
  /// In en, this message translates to:
  /// **'Reports are shown only to your pharmacy. Patient details are never shared.'**
  String get portalReportsOnlyHere;

  /// No description provided for @portalConfirmStock.
  ///
  /// In en, this message translates to:
  /// **'Confirm stock'**
  String get portalConfirmStock;

  /// No description provided for @portalFixStock.
  ///
  /// In en, this message translates to:
  /// **'Fix stock'**
  String get portalFixStock;

  /// No description provided for @portalChooseStatus.
  ///
  /// In en, this message translates to:
  /// **'Choose the correct status'**
  String get portalChooseStatus;

  /// No description provided for @portalReportResolved.
  ///
  /// In en, this message translates to:
  /// **'Report resolved.'**
  String get portalReportResolved;

  /// No description provided for @portalReportReason.
  ///
  /// In en, this message translates to:
  /// **'Reported as: {reason}'**
  String portalReportReason(String reason);

  /// No description provided for @portalReportNote.
  ///
  /// In en, this message translates to:
  /// **'Note: {note}'**
  String portalReportNote(String note);

  /// No description provided for @portalHoursTitle.
  ///
  /// In en, this message translates to:
  /// **'Opening hours'**
  String get portalHoursTitle;

  /// No description provided for @weekdayMon.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get weekdayMon;

  /// No description provided for @weekdayTue.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get weekdayTue;

  /// No description provided for @weekdayWed.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get weekdayWed;

  /// No description provided for @weekdayThu.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get weekdayThu;

  /// No description provided for @weekdayFri.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get weekdayFri;

  /// No description provided for @weekdaySat.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get weekdaySat;

  /// No description provided for @weekdaySun.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get weekdaySun;

  /// No description provided for @hoursOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get hoursOpen;

  /// No description provided for @hoursClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get hoursClosed;

  /// No description provided for @hoursOpenTime.
  ///
  /// In en, this message translates to:
  /// **'Opening time'**
  String get hoursOpenTime;

  /// No description provided for @hoursCloseTime.
  ///
  /// In en, this message translates to:
  /// **'Closing time'**
  String get hoursCloseTime;

  /// No description provided for @hoursAddPeriod.
  ///
  /// In en, this message translates to:
  /// **'Add another period'**
  String get hoursAddPeriod;

  /// No description provided for @hoursRemovePeriod.
  ///
  /// In en, this message translates to:
  /// **'Remove period'**
  String get hoursRemovePeriod;

  /// No description provided for @hoursNightDuty.
  ///
  /// In en, this message translates to:
  /// **'Night duty'**
  String get hoursNightDuty;

  /// No description provided for @hoursNightDutyHint.
  ///
  /// In en, this message translates to:
  /// **'I answer the door for urgent medicine after hours.'**
  String get hoursNightDutyHint;

  /// No description provided for @hoursPermanentlyClosed.
  ///
  /// In en, this message translates to:
  /// **'Permanently closed'**
  String get hoursPermanentlyClosed;

  /// No description provided for @hoursSave.
  ///
  /// In en, this message translates to:
  /// **'Save hours'**
  String get hoursSave;

  /// No description provided for @hoursSaved.
  ///
  /// In en, this message translates to:
  /// **'Opening hours saved.'**
  String get hoursSaved;

  /// No description provided for @hoursUnsavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get hoursUnsavedTitle;

  /// No description provided for @hoursUnsavedBody.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved opening hours.'**
  String get hoursUnsavedBody;

  /// No description provided for @hoursKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get hoursKeepEditing;

  /// No description provided for @hoursDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get hoursDiscard;

  /// No description provided for @hoursErrorEqual.
  ///
  /// In en, this message translates to:
  /// **'A day has the same opening and closing time.'**
  String get hoursErrorEqual;

  /// No description provided for @hoursErrorOverlap.
  ///
  /// In en, this message translates to:
  /// **'Two periods on the same day overlap.'**
  String get hoursErrorOverlap;

  /// No description provided for @hoursErrorAllClosed.
  ///
  /// In en, this message translates to:
  /// **'All days are closed. Tick \"Permanently closed\" to confirm.'**
  String get hoursErrorAllClosed;

  /// No description provided for @commonVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get commonVerified;

  /// No description provided for @commonVerifiedTooltip.
  ///
  /// In en, this message translates to:
  /// **'Verified pharmacy'**
  String get commonVerifiedTooltip;

  /// No description provided for @ratingStarsLabel.
  ///
  /// In en, this message translates to:
  /// **'Rating {rating} out of {max}'**
  String ratingStarsLabel(String rating, int max);

  /// No description provided for @ratingReviews.
  ///
  /// In en, this message translates to:
  /// **'{count} reviews'**
  String ratingReviews(int count);

  /// No description provided for @galleryTitle.
  ///
  /// In en, this message translates to:
  /// **'Design system'**
  String get galleryTitle;

  /// No description provided for @galleryControlsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get galleryControlsTheme;

  /// No description provided for @galleryControlsDirection.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get galleryControlsDirection;

  /// No description provided for @galleryControlsScale.
  ///
  /// In en, this message translates to:
  /// **'Text scale'**
  String get galleryControlsScale;

  /// No description provided for @galleryLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get galleryLight;

  /// No description provided for @galleryDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get galleryDark;

  /// No description provided for @galleryLtr.
  ///
  /// In en, this message translates to:
  /// **'LTR'**
  String get galleryLtr;

  /// No description provided for @galleryRtl.
  ///
  /// In en, this message translates to:
  /// **'RTL'**
  String get galleryRtl;

  /// No description provided for @skeletonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get skeletonLoading;

  /// No description provided for @medicineRelatedAlternativesTitle.
  ///
  /// In en, this message translates to:
  /// **'Same ingredient, different strength or form. Ask your pharmacist.'**
  String get medicineRelatedAlternativesTitle;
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
