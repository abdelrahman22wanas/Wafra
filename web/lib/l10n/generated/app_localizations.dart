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

  /// Title of the email and password login page
  ///
  /// In en, this message translates to:
  /// **'Sign in to Wafra Admin'**
  String get portalAuthSignInTitle;

  /// Explanation under the login title
  ///
  /// In en, this message translates to:
  /// **'Use your approved staff account. Accounts are invite-only.'**
  String get portalAuthSignInSubtitle;

  /// Email field label
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get portalAuthEmail;

  /// Password field label
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get portalAuthPassword;

  /// Login submit button
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get portalAuthSignIn;

  /// Login button label while the request is running
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get portalAuthSigningIn;

  /// Error when password sign-in is refused
  ///
  /// In en, this message translates to:
  /// **'The email or password is incorrect.'**
  String get portalAuthInvalidCredentials;

  /// Error when a TOTP code is refused
  ///
  /// In en, this message translates to:
  /// **'That code is not valid. Check your device time and try again.'**
  String get portalAuthInvalidCode;

  /// Fallback authentication error
  ///
  /// In en, this message translates to:
  /// **'The request could not be completed. Try again.'**
  String get portalAuthGenericError;

  /// Note that the portal has no self-service registration
  ///
  /// In en, this message translates to:
  /// **'There is no public sign-up. Accounts are created by invitation.'**
  String get portalAuthInviteOnly;

  /// Sign-out button and tooltip
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get portalAuthSignOut;

  /// Message after a deliberate sign-out
  ///
  /// In en, this message translates to:
  /// **'You have been signed out.'**
  String get portalAuthSignedOut;

  /// Message after the idle timeout
  ///
  /// In en, this message translates to:
  /// **'You were signed out after 30 minutes of inactivity.'**
  String get portalAuthIdleSignedOut;

  /// Message after the absolute session lifetime
  ///
  /// In en, this message translates to:
  /// **'The 8-hour session ended. Sign in again.'**
  String get portalAuthSessionExpired;

  /// Message when a restored session has no server sign-in time
  ///
  /// In en, this message translates to:
  /// **'Your session could not be verified. Sign in again.'**
  String get portalAuthSessionUnverifiable;

  /// Title shown when build-time Supabase defines are missing
  ///
  /// In en, this message translates to:
  /// **'Portal setup required'**
  String get portalAuthSetupTitle;

  /// Explanation on the setup screen
  ///
  /// In en, this message translates to:
  /// **'The Supabase URL or publishable key was not provided at build time. No network calls are made until both are set.'**
  String get portalAuthSetupBody;

  /// Setup issue for a missing Supabase URL
  ///
  /// In en, this message translates to:
  /// **'SUPABASE_URL is not set.'**
  String get portalAuthSetupMissingUrl;

  /// Setup issue for an invalid Supabase URL
  ///
  /// In en, this message translates to:
  /// **'SUPABASE_URL must be a valid http or https URL.'**
  String get portalAuthSetupInvalidUrl;

  /// Setup issue for a missing publishable key
  ///
  /// In en, this message translates to:
  /// **'SUPABASE_PUBLISHABLE_KEY is not set.'**
  String get portalAuthSetupMissingKey;

  /// Security warning on the setup screen
  ///
  /// In en, this message translates to:
  /// **'Use the publishable key only. Never put a service_role key in the browser or the repository.'**
  String get portalAuthSetupNoServiceKey;

  /// Setup error when Supabase initialisation failed
  ///
  /// In en, this message translates to:
  /// **'The authentication client could not be initialised. Check the URL and publishable key.'**
  String get portalAuthSetupClientUnavailable;

  /// Label above the example build command
  ///
  /// In en, this message translates to:
  /// **'Run from the web directory:'**
  String get portalAuthSetupCommandLabel;

  /// Title of the TOTP enrolment page
  ///
  /// In en, this message translates to:
  /// **'Set up two-factor authentication'**
  String get portalAuthTotpEnrollTitle;

  /// Instructions on the TOTP enrolment page
  ///
  /// In en, this message translates to:
  /// **'Scan the QR code with an authenticator app, then enter the 6-digit code it shows.'**
  String get portalAuthTotpEnrollBody;

  /// Loading label while a TOTP factor is created
  ///
  /// In en, this message translates to:
  /// **'Preparing authenticator…'**
  String get portalAuthTotpPreparing;

  /// Label above the TOTP secret
  ///
  /// In en, this message translates to:
  /// **'Or enter this key manually'**
  String get portalAuthTotpSecretLabel;

  /// Warning under the TOTP secret
  ///
  /// In en, this message translates to:
  /// **'Keep this key private. Do not share it.'**
  String get portalAuthTotpSecretHint;

  /// Accessibility label for the TOTP QR code
  ///
  /// In en, this message translates to:
  /// **'Authenticator QR code'**
  String get portalAuthTotpQrLabel;

  /// TOTP code field label
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get portalAuthTotpCode;

  /// TOTP verify button
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get portalAuthTotpVerify;

  /// TOTP verify button label while the request is running
  ///
  /// In en, this message translates to:
  /// **'Verifying…'**
  String get portalAuthTotpVerifying;

  /// Error when TOTP enrolment cannot start
  ///
  /// In en, this message translates to:
  /// **'Could not start authenticator setup.'**
  String get portalAuthTotpEnrollmentFailed;

  /// Retry button for TOTP enrolment
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get portalAuthTotpRetry;

  /// Title of the TOTP challenge page
  ///
  /// In en, this message translates to:
  /// **'Two-factor verification'**
  String get portalAuthTotpChallengeTitle;

  /// Instructions on the TOTP challenge page
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code from your authenticator app.'**
  String get portalAuthTotpChallengeBody;

  /// Title of the 25-minute idle warning
  ///
  /// In en, this message translates to:
  /// **'Your session is about to end'**
  String get portalAuthIdleWarningTitle;

  /// Body of the 25-minute idle warning
  ///
  /// In en, this message translates to:
  /// **'There has been no activity for 25 minutes. You will be signed out automatically in 5 minutes.'**
  String get portalAuthIdleWarningBody;

  /// Button that resets the idle timer
  ///
  /// In en, this message translates to:
  /// **'Stay signed in'**
  String get portalAuthStaySignedIn;

  /// Loading label while the session is restored
  ///
  /// In en, this message translates to:
  /// **'Checking your session…'**
  String get portalAuthStarting;

  /// Label before the signed-in email address
  ///
  /// In en, this message translates to:
  /// **'Signed in as'**
  String get portalAuthSignedInAs;

  /// Sign-out link on the TOTP pages
  ///
  /// In en, this message translates to:
  /// **'Use a different account'**
  String get portalAuthUseDifferentAccount;

  /// Login validation for an empty email
  ///
  /// In en, this message translates to:
  /// **'Enter your email.'**
  String get portalAuthEmailRequired;

  /// Login validation for a malformed email
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get portalAuthEmailInvalid;

  /// Login validation for an empty password
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get portalAuthPasswordRequired;

  /// TOTP validation for an empty code
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code.'**
  String get portalAuthCodeRequired;

  /// TOTP validation for a code that is not six digits
  ///
  /// In en, this message translates to:
  /// **'The code must be 6 digits.'**
  String get portalAuthCodeInvalidLength;

  /// Title when portal_me refuses the account
  ///
  /// In en, this message translates to:
  /// **'No portal access'**
  String get portalAuthNoAccessTitle;

  /// Neutral no-access explanation that does not reveal the reason
  ///
  /// In en, this message translates to:
  /// **'This account is not authorized to use the portal. Sign out and use an approved account.'**
  String get portalAuthNoAccessBody;

  /// Title when the portal_me access check cannot be completed
  ///
  /// In en, this message translates to:
  /// **'Could not verify portal access'**
  String get portalAuthAccessErrorTitle;

  /// Retryable access-check error that does not reveal the reason
  ///
  /// In en, this message translates to:
  /// **'The server could not be reached. Check your connection and try again.'**
  String get portalAuthAccessErrorBody;

  /// Retry button for a failed access check
  ///
  /// In en, this message translates to:
  /// **'Try again'**
+  String get curationUnavailable;
  String get curationLoadError;
  String get curationDetailError;
  String get curationRxStatus;
  String get curationEquivalence;
  String get curationProposals;
  String get curationNewProposal;
  String get curationNoProposals;
  String get curationDraft;
  String get curationSubmitted;
  String get curationApproved;
  String get curationRejected;
  String get curationPublished;
  String get curationWithdrawn;
  String get curationProposedBy;
  String get curationBundleVersion;
  String get curationTitle;
  String get curationRationale;
  String get curationAddItem;
  String get curationItemType;
  String get curationRxSet;
  String get curationExclude;
  String get curationPrefer;
  String get curationMatchKey;
  String get curationValueJson;
  String get curationSourceUrl;
  String get curationDeleteItem;
  String get curationDeleteItemTitle;
  String get curationSaveError;
  String get curationStaleBase;
  String get curationPayloadInvalid;
  String get curationItems;
  String get curationNoItems;
  String get curationProposedBundle;
  String get curationSubmit;
  String get curationWithdraw;
  String get curationWithdrawTitle;
  String get curationApproveTitle;
  String get curationRejectTitle;
  String get curationPublishTitle;
  String get curationReviewNoteRequired;
  String get curationReviewNoteOptional;
  String get curationReviewApprove;
  String get curationPublish;
  String get portalAuthAccessRetry;

  String get portalCancel;
  String get portalConfirm;
  String get directorySearchHint;
  String get directoryRefresh;
  String get directoryUnavailable;
  String get directoryLoadError;
  String get directoryRetry;
  String get directoryEmpty;
  String get directoryResults;
  String get directoryLoadMore;
  String get directoryNoAddress;
  String get directorySampleData;
  String get directoryVerified;
  String get directoryPending;
  String get directoryVerify;
  String get directoryUnverify;
  String get directoryVerifyTitle;
  String get directoryUnverifyTitle;
  String get directoryReasonLabel;
  String get directorySaveError;
  String get approvalSearchHint;
  String get approvalStatus;
  String get approvalPending;
  String get approvalNeedsInfo;
  String get approvalDecided;
  String get approvalAll;
  String get approvalUnavailable;
  String get approvalLoadError;
  String get approvalEmpty;
  String get approvalApproveTitle;
  String get approvalRejectTitle;
  String get approvalInfoTitle;
  String get approvalPharmacyId;
  String get approvalNoteRequired;
  String get approvalNoteOptional;
  String get approvalSaveError;
  String get approvalUnknownDate;
  String get approvalUnknownPerson;
  String get approvalLegacyRequest;
  String get approvalRequestInfo;
  String get approvalReject;
  String get approvalApprove;
  String get approvalApproved;
  String get approvalRejected;
  String get approvalWithdrawn;
  String get catalogueUnavailable;
  String get catalogueLoadError;
  String get catalogueNoBuilds;
  String get catalogueBuild;
  String get catalogueVersion;
  String get catalogueRows;
  String get catalogueSchema;
  String get catalogueSource;
  String get catalogueLicense;
  String get catalogueChecksum;
  String get catalogueQualityMetrics;
  String get catalogueNoMetrics;
  String get catalogueNotMeasured;
  String get catalogueDenominator;
  String get catalogueIssueQueue;
  String get catalogueNewIssue;
  String get catalogueMedicineId;
  String get catalogueIssueType;
  String get catalogueSeverity;
  String get catalogueMinor;
  String get catalogueModerate;
  String get catalogueMajor;
  String get catalogueNoteOptional;
  String get catalogueSaveError;
  String get catalogueFilterStatus;
  String get catalogueAllStatuses;
  String get catalogueOpen;
  String get catalogueTriaged;
  String get catalogueResolved;
  String get catalogueWontFix;
  String get catalogueNoIssues;
  String get catalogueNoMedicineId;
  String get catalogueAssignedTo;
  String get catalogueMarkTriaged;
  String get catalogueResolve;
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
