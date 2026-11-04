// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Wafra';

  @override
  String get appTagline => 'Find your medicine nearby';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonSave => 'Save';

  @override
  String get commonClose => 'Close';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonSearch => 'Search';

  @override
  String get commonClear => 'Clear';

  @override
  String get commonApply => 'Apply';

  @override
  String get commonDone => 'Done';

  @override
  String get commonOffline => 'You\'re offline. Showing saved data.';

  @override
  String get commonUndo => 'Undo';

  @override
  String get commonSeeAll => 'See all';

  @override
  String get commonOpenInMaps => 'Open in Google Maps';

  @override
  String get commonCall => 'Call';

  @override
  String commonKm(String distance) {
    return '$distance km';
  }

  @override
  String get statusInStock => 'In stock';

  @override
  String get statusLowStock => 'Low stock';

  @override
  String get statusOutOfStock => 'Out of stock';

  @override
  String get statusUnconfirmed => 'Unconfirmed';

  @override
  String get timeJustNow => 'Just now';

  @override
  String timeMinutesAgo(int count) {
    return '$count min ago';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count h ago';
  }

  @override
  String timeDaysAgo(int count) {
    return '$count d ago';
  }

  @override
  String get timeUnconfirmedHint => 'Reported more than 24h ago';

  @override
  String get navHome => 'Home';

  @override
  String get navSearch => 'Search';

  @override
  String get navPharmacies => 'Pharmacies';

  @override
  String get navUpdates => 'Updates';

  @override
  String get navProfile => 'Profile';

  @override
  String get authWelcomeTitle => 'Welcome to Wafra';

  @override
  String get authWelcomeSubtitle =>
      'Sign in to find and update medicine availability.';

  @override
  String get authPhoneLabel => 'Mobile number';

  @override
  String get authPhoneHint => '01xxxxxxxxx';

  @override
  String get authSendOtp => 'Send code';

  @override
  String get authOtpTitle => 'Enter the code';

  @override
  String authOtpSubtitle(String phone) {
    return 'We sent a 6-digit code to $phone.';
  }

  @override
  String get authOtpLabel => 'Verification code';

  @override
  String get authVerify => 'Verify';

  @override
  String get authResend => 'Resend code';

  @override
  String get authChooseRole => 'Choose your role';

  @override
  String get authRolePatient => 'Patient';

  @override
  String get authRolePharmacist => 'Pharmacist';

  @override
  String get authLogout => 'Log out';

  @override
  String get authPhoneRequired => 'Enter your mobile number';

  @override
  String get authInvalidPhone => 'Enter a valid Egyptian mobile number';

  @override
  String get authInvalidOtp => 'Enter the 6-digit code';

  @override
  String get authOtpSent => 'Code sent. For development use 123456.';

  @override
  String get authVerificationPending => 'Verification pending review';

  @override
  String get searchTitle => 'Search medicines';

  @override
  String get searchHint => 'Medicine name or active ingredient';

  @override
  String get searchRecent => 'Recent searches';

  @override
  String get searchClearRecent => 'Clear';

  @override
  String get searchNoRecent => 'No recent searches yet';

  @override
  String get searchNoResults => 'No medicines matched';

  @override
  String get searchNoResultsHint =>
      'Try the active ingredient or check the spelling.';

  @override
  String get searchFilterInStock => 'Available only';

  @override
  String get searchFilterOpenNow => 'Open now';

  @override
  String get medicineDetailsTitle => 'Medicine details';

  @override
  String get medicineActiveIngredient => 'Active ingredient';

  @override
  String get medicineStrength => 'Strength';

  @override
  String get medicineForm => 'Form';

  @override
  String get medicinePrescriptionOnly => 'Prescription only';

  @override
  String get medicineRxUnknown => 'Ask your pharmacist';

  @override
  String get medicineDescription => 'Description';

  @override
  String get medicineAvailableAt => 'Available at';

  @override
  String medicineStockCount(int count) {
    return 'Available at $count pharmacies';
  }

  @override
  String get medicineNoPharmacies =>
      'No pharmacy has reported this medicine yet.';

  @override
  String get medicineAlternatives => 'Alternatives';

  @override
  String get medicineAlternativesHint =>
      'Equivalents share an active ingredient with this product; both must have a known strength and dosage form. A product with an unknown strength or form is never shown as an alternative. Always check with your doctor or pharmacist.';

  @override
  String get medicineAlternativesNone =>
      'No equivalent with this active ingredient is available nearby.';

  @override
  String get medicineEquivalentsUnparsed =>
      'Equivalents can\'t be shown because this product\'s strength or dosage form isn\'t known.';

  @override
  String get medicineAskToVerify =>
      'Always confirm with your doctor or pharmacist before use.';

  @override
  String get formTablet => 'Tablet';

  @override
  String get formCapsule => 'Capsule';

  @override
  String get formSyrup => 'Syrup';

  @override
  String get formInjection => 'Injection';

  @override
  String get formCream => 'Cream';

  @override
  String get formDrops => 'Drops';

  @override
  String get formInhaler => 'Inhaler';

  @override
  String get formOintment => 'Ointment';

  @override
  String get formSuppository => 'Suppository';

  @override
  String get formSachet => 'Sachet';

  @override
  String get pharmaciesTitle => 'Pharmacies';

  @override
  String get pharmaciesNearby => 'Nearby pharmacies';

  @override
  String get pharmacyOpenNow => 'Open now';

  @override
  String get pharmacyClosed => 'Closed';

  @override
  String pharmacyOpenUntil(String time) {
    return 'Open until $time';
  }

  @override
  String pharmacyOpensAt(String time) {
    return 'Opens at $time';
  }

  @override
  String pharmacyReliability(int percent) {
    return 'Reliability $percent%';
  }

  @override
  String get pharmacyNew => 'New';

  @override
  String get pharmacyDirections => 'Directions';

  @override
  String pharmacyLastUpdated(String relative) {
    return 'Last updated $relative';
  }

  @override
  String get stockUpdateTitle => 'Update stock';

  @override
  String get stockUpdatePrompt => 'What is the current status?';

  @override
  String get stockUpdateInStock => 'In stock';

  @override
  String get stockUpdateLowStock => 'Few left';

  @override
  String get stockUpdateOutOfStock => 'Out of stock';

  @override
  String get stockUpdateSubmitting => 'Submitting…';

  @override
  String get stockUpdateSuccess => 'Thanks! Your update is live.';

  @override
  String get updatesSelectPharmacy => 'Select your pharmacy';

  @override
  String get updatesSelectMedicine => 'Select a medicine';

  @override
  String get updatesNoCurrentReport => 'No report yet for this medicine.';

  @override
  String get stockUpdateStaleNotice =>
      'A newer update already exists; the older one was dropped.';

  @override
  String get twoTapInstruction => 'Tap the same option again to confirm';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileName => 'Name';

  @override
  String get profileLanguage => 'Language';

  @override
  String get profileTheme => 'Appearance';

  @override
  String profileSignedInAs(String phone) {
    return 'Signed in as $phone';
  }

  @override
  String get themeModeSystem => 'System';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get profileNotifications => 'Notifications';

  @override
  String get profileAbout => 'About Wafra';

  @override
  String get profileContributions => 'Contributions';

  @override
  String get profileMyReports => 'My stock reports';

  @override
  String get profileGuest => 'Guest';

  @override
  String get profileLogin => 'Sign in';

  @override
  String get aboutTitle => 'About';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutMockNotice =>
      'Phase 1 uses clearly labelled mock data (city: Kafr Az-Zayyat).';

  @override
  String get medicalNoticeTitle => 'Medical notice';

  @override
  String get medicalNoticeBody =>
      'Wafra only helps you locate stock. It is not medical advice and never replaces a doctor or pharmacist.';

  @override
  String get errorNetwork => 'No internet connection.';

  @override
  String get errorTimeout => 'The request timed out. Please try again.';

  @override
  String get errorUnauthorized => 'Please sign in again.';

  @override
  String get errorNotFound => 'We could not find what you asked for.';

  @override
  String get errorServer => 'Something went wrong on our side.';

  @override
  String get errorUnknown => 'Something went wrong.';

  @override
  String get errorValidation => 'Please check your input.';

  @override
  String get comingSoonTitle => 'Coming soon';

  @override
  String get comingSoonBody => 'This section is part of a later Phase 1 step.';

  @override
  String get onboardingTitle1 => 'Find medicines near you';

  @override
  String get onboardingBody1 =>
      'Search any medicine and see which pharmacies around Kafr Az-Zayyat have it.';

  @override
  String get onboardingTitle2 => 'Know it is in stock';

  @override
  String get onboardingBody2 =>
      'Pharmacists keep availability up to date, so you know before you go.';

  @override
  String get onboardingTitle3 => 'A safe alternative';

  @override
  String get onboardingBody3 =>
      'When something is out of stock, Wafra only suggests equivalents with the same active ingredient, strength and form.';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingGetStarted => 'Get started';

  @override
  String get authOtpDevHint => 'Development build: use code 123456.';

  @override
  String get authPrivacyPrefix => 'By continuing you agree to the';

  @override
  String get authPrivacyLink => 'Privacy Policy';

  @override
  String get authWrongOtp => 'That code is not correct. Try again.';

  @override
  String get authOtpResent => 'A new code was sent.';

  @override
  String get authChangeNumber => 'Change number';

  @override
  String authResendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get authSignOut => 'Log out';

  @override
  String get roleTitle => 'How will you use Wafra?';

  @override
  String get roleSubtitle =>
      'Choose the account type that fits you. Each account has one role.';

  @override
  String get rolePatientTitle => 'I am looking for a medicine';

  @override
  String get rolePatientDescription =>
      'Search what is available in pharmacies around you.';

  @override
  String get rolePharmacistTitle => 'I work at a pharmacy';

  @override
  String get rolePharmacistDescription =>
      'Keep your pharmacy\'s stock status up to date for patients.';

  @override
  String get verificationPendingTitle => 'Verification pending';

  @override
  String get verificationPendingBody =>
      'Thanks for registering your pharmacy. An administrator will verify your licence before your updates go live.';

  @override
  String get verificationStep1 => 'We received your pharmacy details.';

  @override
  String get verificationStep2 =>
      'An operator checks your licence, usually within one working day.';

  @override
  String get verificationStep3 =>
      'Once verified, you can publish stock updates.';

  @override
  String get verificationSimulateDev => 'Simulate approval (dev)';

  @override
  String get profileDataAndPrivacy => 'Data and privacy';

  @override
  String get profileDeleteAccount => 'Delete account';

  @override
  String get profileDeleteAccountTitle => 'Delete account?';

  @override
  String get profileDeleteAccountBody =>
      'This clears your session and all local data on this device. Server-side deletion is not available in Phase 1.';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonDirections => 'Directions';

  @override
  String freshnessConfirmed(Object relative) {
    return 'Confirmed $relative';
  }

  @override
  String get altSameIngredient => 'Same ingredient';

  @override
  String medicineInStockAtPharmacies(Object count) {
    return 'In stock at $count pharmacies';
  }

  @override
  String get medicineFind => 'Find';

  @override
  String get homeCommonMedicines => 'Common medications';

  @override
  String get homeSafetyHint =>
      'Stock status is reported by nearby pharmacies. Confirm availability with the pharmacy before you go.';

  @override
  String get searchByIngredient => 'Search by active ingredient';

  @override
  String get searchSuggestions => 'Suggestions';

  @override
  String get searchNoReport => 'No report yet';

  @override
  String get searchBarcodeTooltip => 'Scan a barcode';

  @override
  String get filterInStock => 'In stock';

  @override
  String get filterNearest => 'Nearest';

  @override
  String get filterOpenNow => 'Open now';

  @override
  String get sectionNearestWithStock => 'Nearest with stock';

  @override
  String get sectionUnconfirmedReports => 'Unconfirmed reports';

  @override
  String get sectionUnconfirmedHint =>
      'Older than 24 hours. Confirm before you go.';

  @override
  String get statusNeedsCheck => 'Needs check';

  @override
  String get sectionNeedsCheckReports => 'Reports needing a check';

  @override
  String get sectionNeedsCheckHint =>
      'A patient flagged this. Confirm before you go.';

  @override
  String medicineInStockAtPharmaciesNeedsCheck(int count, int needsCheck) {
    return 'In stock at $count pharmacies ($needsCheck need a check)';
  }

  @override
  String medicineNeedsCheckCount(int count) {
    return '$count need a check';
  }

  @override
  String get pharmacyInStockHere => 'In stock here';

  @override
  String get pharmacyInStockHereEmpty =>
      'No medicines are confirmed in stock here yet.';

  @override
  String get searchViewList => 'List';

  @override
  String get searchViewMap => 'Map';

  @override
  String get searchViewMapNote => 'The interactive map opens in Google Maps.';

  @override
  String get medicineReferencePrice => 'Reference price';

  @override
  String get medicineReferencePriceCaption =>
      'Reference price only. Prices may have changed.';

  @override
  String get medicineNotAvailableNearby => 'Not available nearby.';

  @override
  String medicineOutSummaryInStock(Object count) {
    return '$count equivalents are in stock.';
  }

  @override
  String get medicineSetRestockAlert => 'Set restock alert';

  @override
  String get medicineAlertMeWhenBack => 'Alert me when back';

  @override
  String get restockAlertSet =>
      'We will alert you when this medicine is back in stock.';

  @override
  String get restockAlertCleared => 'Restock alert cancelled.';

  @override
  String get medicineEquivalentsTitle => 'Equivalents';

  @override
  String get medicineDataAndSources => 'Data and sources';

  @override
  String get aboutDataTitle => 'What you see';

  @override
  String get aboutDataDescription =>
      'Pharmacist-confirmed reports are listed first. Reports older than 24 hours are marked Unconfirmed.';

  @override
  String get aboutDatasetCredit => 'Drug data: Egyptian drug database (CC0).';

  @override
  String aboutDatasetUpdated(String date) {
    return 'Dataset updated: $date';
  }

  @override
  String get aboutDatasetSource => 'View the dataset source';

  @override
  String get aboutDatasetDisclaimer =>
      'Reference prices shown for information only and may have changed. Confirm with your pharmacist and the EDA.';

  @override
  String get pharmacyDetailsTitle => 'Pharmacy details';

  @override
  String get pharmacyReportWrongStock => 'Report wrong stock';

  @override
  String get pharmacyFindMedicineHere => 'Find a medicine here';

  @override
  String get pharmacyFindMedicineHint => 'Search a medicine name';

  @override
  String get pharmacyFindMedicinePrompt =>
      'Search for a medicine to see its reported stock here, or to correct it.';

  @override
  String get pharmacyNoMedicinesFound => 'No medicines matched';

  @override
  String get reportSheetTitle => 'Report wrong stock';

  @override
  String reportSheetSubtitle(String medicine, String pharmacy) {
    return 'Tell us the real stock of $medicine at $pharmacy.';
  }

  @override
  String get reportSheetStatusPrompt => 'Current status';

  @override
  String get reportSheetNoteLabel => 'Note (optional)';

  @override
  String get reportSheetNoteHint => 'For example: asked the pharmacist today.';

  @override
  String get reportSheetSubmit => 'Submit report';

  @override
  String get reportSheetSubmitted =>
      'Thanks! Your report helps update the stock.';

  @override
  String get reportSheetPatientNotice =>
      'Your report is shown as a patient report and reviewed by pharmacies.';

  @override
  String get reportSheetReasonPrompt => 'What did you find?';

  @override
  String get reportReasonNotThere => 'Not there';

  @override
  String get reportReasonWrongItem => 'Wrong item';

  @override
  String get reportReasonClosed => 'Closed';

  @override
  String get reportSheetPrivacyHint => 'Do not include personal information.';

  @override
  String get reportSheetThanksTitle => 'Thanks for the heads-up';

  @override
  String get reportSheetThanksBody =>
      'We will ask the pharmacy to confirm the stock.';

  @override
  String get reportSheetLimitReached =>
      'You already reported this today. Try again tomorrow.';

  @override
  String get navAlerts => 'Alerts';

  @override
  String get alertsPermissionTitle => 'Stay in the loop';

  @override
  String get alertsPermissionBody =>
      'We only notify you about medicines you follow.';

  @override
  String get alertsPermissionAllow => 'Allow notifications';

  @override
  String get alertsPermissionNotNow => 'Not now';

  @override
  String get alertsPermissionDeniedHint =>
      'Notifications are off. You will still see new alerts here in this tab.';

  @override
  String get alertsPermissionEnable => 'Enable notifications';

  @override
  String get alertsFollowingTitle => 'Medicines you follow';

  @override
  String get alertsSheetBody =>
      'We will alert you when this medicine is available at a pharmacy near you.';

  @override
  String get alertsRadiusLabel => 'Alert radius';

  @override
  String alertsRadiusKm(String km) {
    return '$km km';
  }

  @override
  String alertsRadiusSummary(String radius) {
    return 'Within $radius';
  }

  @override
  String get alertsMockLimitation =>
      'In this pilot, alerts only work for stock changes recorded on this device.';

  @override
  String get alertsFollow => 'Follow';

  @override
  String get alertsUpdate => 'Update';

  @override
  String get alertsUnfollow => 'Unfollow';

  @override
  String get alertsEdit => 'Edit';

  @override
  String get alertsDelete => 'Delete';

  @override
  String alertsRemoved(String name) {
    return 'Removed $name from your alerts.';
  }

  @override
  String get alertsRecentTitle => 'Recent alerts';

  @override
  String get alertsClearRecent => 'Clear';

  @override
  String get alertsRecentEmpty => 'No alerts yet. They will appear here.';

  @override
  String alertsAlert(String medicine, String pharmacy) {
    return '$medicine is now available at $pharmacy.';
  }

  @override
  String get alertsNotificationTitle => 'Back in stock';

  @override
  String get alertsDevRecheck => 'Check now (dev)';

  @override
  String get alertsEmptyTitle => 'No medicines followed yet';

  @override
  String get alertsEmptyBody =>
      'Follow a medicine to be alerted when it is back in stock nearby.';

  @override
  String get alertsFindMedicine => 'Find a medicine';

  @override
  String get savedTitle => 'Saved';

  @override
  String get savedSegmentMedicines => 'Medicines';

  @override
  String get savedSegmentPharmacies => 'Pharmacies';

  @override
  String get savedEmptyMedicines => 'No saved medicines';

  @override
  String get savedEmptyPharmacies => 'No saved pharmacies';

  @override
  String get savedEmptyHint =>
      'Tap the heart on a medicine or pharmacy to save it here.';

  @override
  String get savedAdd => 'Save';

  @override
  String get savedRemove => 'Remove from saved';

  @override
  String get profileSaved => 'Saved';

  @override
  String get profileBarcodeLinks => 'My barcode links';

  @override
  String get barcodeScanHint => 'Point the camera at the barcode on the box.';

  @override
  String get barcodeTorchOn => 'Turn on the light';

  @override
  String get barcodeTorchOff => 'Turn off the light';

  @override
  String get barcodeClose => 'Close the scanner';

  @override
  String get barcodeFoundAnnounce => 'Barcode found';

  @override
  String get barcodeNotRecognisedAnnounce => 'Barcode not recognised';

  @override
  String get barcodePermissionTitle => 'Use the camera to scan';

  @override
  String get barcodePermissionBody =>
      'The camera is used only to read barcodes. Nothing is saved or uploaded.';

  @override
  String get barcodePermissionDeniedHint =>
      'Camera access is off. Turn it on in your phone settings to scan, or type the barcode below.';

  @override
  String get barcodePermissionAllow => 'Allow camera';

  @override
  String get barcodePermissionEnable => 'Open settings';

  @override
  String get barcodeCameraErrorTitle => 'Camera isn\'t available';

  @override
  String get barcodeCameraErrorBody =>
      'We couldn\'t start the camera. Type the barcode below instead.';

  @override
  String get barcodeManualLabel => 'Enter the barcode';

  @override
  String get barcodeManualPlaceholder => '8 to 14 digits';

  @override
  String get barcodeManualHint =>
      'You can always type the number printed under the barcode.';

  @override
  String get barcodeManualSubmit => 'Search';

  @override
  String get barcodeManualInvalid => 'Enter 8 to 14 digits.';

  @override
  String get barcodeUnknownTitle => 'Barcode not recognised.';

  @override
  String get barcodeUnknownBody =>
      'This barcode isn\'t linked to a medicine yet. Search by name, or link it to a medicine yourself.';

  @override
  String get barcodeSearchByName => 'Search by name';

  @override
  String get barcodeLinkAction => 'Link this barcode to a medicine';

  @override
  String get barcodeLinkTitle => 'Link this barcode';

  @override
  String get barcodeLinkSearchHint =>
      'Search for the medicine printed on the box';

  @override
  String get barcodeConfirmNotice =>
      'Make sure this matches the box. Your link is saved on this device only.';

  @override
  String barcodeLinkReplaces(String medicine) {
    return 'This will replace the current link to $medicine.';
  }

  @override
  String get barcodeSaveLink => 'Save link';

  @override
  String get barcodeLinkChange => 'Choose another medicine';

  @override
  String barcodeLinkSaved(String medicine) {
    return 'Linked to $medicine.';
  }

  @override
  String get barcodePackSize => 'Pack size';

  @override
  String get barcodePersonalNote =>
      'These links are personal and saved only on this device. They are not verified by a pharmacy.';

  @override
  String get barcodeLinksTitle => 'Barcode links';

  @override
  String get barcodeLinksEmpty => 'No barcode links yet';

  @override
  String get barcodeLinksEmptyHint =>
      'Scan a barcode, then link it to a medicine to find it faster next time.';

  @override
  String get barcodeLinkRemove => 'Remove link';

  @override
  String get barcodeLinkRemoved => 'Link removed.';

  @override
  String get barcodeLinkedByYou => 'Linked by you';

  @override
  String get portalMyPharmacy => 'My pharmacy';

  @override
  String get portalNoPharmacyTitle => 'No pharmacy linked';

  @override
  String get portalNoPharmacyBody =>
      'We couldn\'t match your account to a pharmacy. Sign in again or contact support.';

  @override
  String get portalStockSearchHint => 'Search a medicine to update';

  @override
  String get portalOfflineBanner =>
      'You\'re offline. Updates are saved and sent when you\'re back online.';

  @override
  String get portalPendingSync => 'Waiting to sync';

  @override
  String get portalConfirmCorrect => 'Confirm still correct';

  @override
  String get portalConfirmedStill => 'Marked as still correct.';

  @override
  String portalUpdatedTo(String status) {
    return 'Updated to $status.';
  }

  @override
  String get portalSameStatus => 'Already set to that status.';

  @override
  String get portalUpdateFailed =>
      'Couldn\'t save the update. Please try again.';

  @override
  String get portalOlderDropped =>
      'An older update wasn\'t sent because a newer one replaced it.';

  @override
  String get portalSynced => 'Updates sent.';

  @override
  String get portalSimulateOffline => 'Simulate offline (dev)';

  @override
  String get portalOpenReports => 'Needs check';

  @override
  String get portalOpenHours => 'Opening hours';

  @override
  String get portalUpdatedRecently => 'Updated recently';

  @override
  String get portalNoRecentItems => 'No recent items yet.';

  @override
  String get portalNoUpdatesYet => 'No updates yet today.';

  @override
  String get portalReportsTitle => 'Needs check';

  @override
  String get portalReportsEmptyTitle => 'No open reports';

  @override
  String get portalReportsEmptyBody =>
      'Reports from patients will appear here.';

  @override
  String get portalReportsOnlyHere =>
      'Reports are shown only to your pharmacy. Patient details are never shared.';

  @override
  String get portalConfirmStock => 'Confirm stock';

  @override
  String get portalFixStock => 'Fix stock';

  @override
  String get portalChooseStatus => 'Choose the correct status';

  @override
  String get portalReportResolved => 'Report resolved.';

  @override
  String portalReportReason(String reason) {
    return 'Reported as: $reason';
  }

  @override
  String portalReportNote(String note) {
    return 'Note: $note';
  }

  @override
  String get portalHoursTitle => 'Opening hours';

  @override
  String get weekdayMon => 'Monday';

  @override
  String get weekdayTue => 'Tuesday';

  @override
  String get weekdayWed => 'Wednesday';

  @override
  String get weekdayThu => 'Thursday';

  @override
  String get weekdayFri => 'Friday';

  @override
  String get weekdaySat => 'Saturday';

  @override
  String get weekdaySun => 'Sunday';

  @override
  String get hoursOpen => 'Open';

  @override
  String get hoursClosed => 'Closed';

  @override
  String get hoursOpenTime => 'Opening time';

  @override
  String get hoursCloseTime => 'Closing time';

  @override
  String get hoursAddPeriod => 'Add another period';

  @override
  String get hoursRemovePeriod => 'Remove period';

  @override
  String get hoursNightDuty => 'Night duty';

  @override
  String get hoursNightDutyHint =>
      'I answer the door for urgent medicine after hours.';

  @override
  String get hoursPermanentlyClosed => 'Permanently closed';

  @override
  String get hoursSave => 'Save hours';

  @override
  String get hoursSaved => 'Opening hours saved.';

  @override
  String get hoursUnsavedTitle => 'Discard changes?';

  @override
  String get hoursUnsavedBody => 'You have unsaved opening hours.';

  @override
  String get hoursKeepEditing => 'Keep editing';

  @override
  String get hoursDiscard => 'Discard';

  @override
  String get hoursErrorEqual => 'A day has the same opening and closing time.';

  @override
  String get hoursErrorOverlap => 'Two periods on the same day overlap.';

  @override
  String get hoursErrorAllClosed =>
      'All days are closed. Tick \"Permanently closed\" to confirm.';

  @override
  String get commonVerified => 'Verified';

  @override
  String get commonVerifiedTooltip => 'Verified pharmacy';

  @override
  String ratingStarsLabel(String rating, int max) {
    return 'Rating $rating out of $max';
  }

  @override
  String ratingReviews(int count) {
    return '$count reviews';
  }

  @override
  String get galleryTitle => 'Design system';

  @override
  String get galleryControlsTheme => 'Theme';

  @override
  String get galleryControlsDirection => 'Direction';

  @override
  String get galleryControlsScale => 'Text scale';

  @override
  String get galleryLight => 'Light';

  @override
  String get galleryDark => 'Dark';

  @override
  String get galleryLtr => 'LTR';

  @override
  String get galleryRtl => 'RTL';

  @override
  String get skeletonLoading => 'Loading…';

  @override
  String get medicineRelatedAlternativesTitle =>
      'Same ingredient, different strength or form. Ask your pharmacist.';
}
