// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get portalAppTitle => 'Wafra Admin';

  @override
  String get portalAppTagline => 'Operations portal';

  @override
  String get portalNavLogin => 'Login';

  @override
  String get portalNavApprovals => 'Pharmacy approvals';

  @override
  String get portalNavDirectory => 'Pharmacy directory';

  @override
  String get portalNavCatalogue => 'Catalogue quality';

  @override
  String get portalNavRxStatus => 'Prescription status';

  @override
  String get portalNavEquivalence => 'Equivalence review';

  @override
  String get portalNavDashboard => 'Shortage dashboard';

  @override
  String get portalNavExport => 'Export';

  @override
  String get portalNavAudit => 'Audit log';

  @override
  String get portalNavStaff => 'Staff and roles';

  @override
  String get portalNotImplemented => 'Not implemented yet';

  @override
  String get portalNotImplementedBody =>
      'This page is part of the planned portal. It will be built in a later stage.';

  @override
  String get portalLanguage => 'Language';

  @override
  String get portalLanguageEnglish => 'English';

  @override
  String get portalLanguageArabic => 'العربية';

  @override
  String get portalMenu => 'Menu';

  @override
  String get portalPreviewBanner =>
      'Preview shell — no backend connection in this build.';

  @override
  String get portalAuthSignInTitle => 'Sign in to Wafra Admin';

  @override
  String get portalAuthSignInSubtitle =>
      'Use your approved staff account. Accounts are invite-only.';

  @override
  String get portalAuthEmail => 'Email';

  @override
  String get portalAuthPassword => 'Password';

  @override
  String get portalAuthSignIn => 'Sign in';

  @override
  String get portalAuthSigningIn => 'Signing in…';

  @override
  String get portalAuthInvalidCredentials =>
      'The email or password is incorrect.';

  @override
  String get portalAuthInvalidCode =>
      'That code is not valid. Check your device time and try again.';

  @override
  String get portalAuthGenericError =>
      'The request could not be completed. Try again.';

  @override
  String get portalAuthInviteOnly =>
      'There is no public sign-up. Accounts are created by invitation.';

  @override
  String get portalAuthSignOut => 'Sign out';

  @override
  String get portalAuthSignedOut => 'You have been signed out.';

  @override
  String get portalAuthIdleSignedOut =>
      'You were signed out after 30 minutes of inactivity.';

  @override
  String get portalAuthSessionExpired =>
      'The 8-hour session ended. Sign in again.';

  @override
  String get portalAuthSessionUnverifiable =>
      'Your session could not be verified. Sign in again.';

  @override
  String get portalAuthSetupTitle => 'Portal setup required';

  @override
  String get portalAuthSetupBody =>
      'The Supabase URL or publishable key was not provided at build time. No network calls are made until both are set.';

  @override
  String get portalAuthSetupMissingUrl => 'SUPABASE_URL is not set.';

  @override
  String get portalAuthSetupInvalidUrl =>
      'SUPABASE_URL must be a valid http or https URL.';

  @override
  String get portalAuthSetupMissingKey =>
      'SUPABASE_PUBLISHABLE_KEY is not set.';

  @override
  String get portalAuthSetupNoServiceKey =>
      'Use the publishable key only. Never put a service_role key in the browser or the repository.';

  @override
  String get portalAuthSetupClientUnavailable =>
      'The authentication client could not be initialised. Check the URL and publishable key.';

  @override
  String get portalAuthSetupCommandLabel => 'Run from the web directory:';

  @override
  String get portalAuthTotpEnrollTitle => 'Set up two-factor authentication';

  @override
  String get portalAuthTotpEnrollBody =>
      'Scan the QR code with an authenticator app, then enter the 6-digit code it shows.';

  @override
  String get portalAuthTotpPreparing => 'Preparing authenticator…';

  @override
  String get portalAuthTotpSecretLabel => 'Or enter this key manually';

  @override
  String get portalAuthTotpSecretHint =>
      'Keep this key private. Do not share it.';

  @override
  String get portalAuthTotpQrLabel => 'Authenticator QR code';

  @override
  String get portalAuthTotpCode => 'Verification code';

  @override
  String get portalAuthTotpVerify => 'Verify';

  @override
  String get portalAuthTotpVerifying => 'Verifying…';

  @override
  String get portalAuthTotpEnrollmentFailed =>
      'Could not start authenticator setup.';

  @override
  String get portalAuthTotpRetry => 'Try again';

  @override
  String get portalAuthTotpChallengeTitle => 'Two-factor verification';

  @override
  String get portalAuthTotpChallengeBody =>
      'Enter the 6-digit code from your authenticator app.';

  @override
  String get portalAuthIdleWarningTitle => 'Your session is about to end';

  @override
  String get portalAuthIdleWarningBody =>
      'There has been no activity for 25 minutes. You will be signed out automatically in 5 minutes.';

  @override
  String get portalAuthStaySignedIn => 'Stay signed in';

  @override
  String get portalAuthStarting => 'Checking your session…';

  @override
  String get portalAuthSignedInAs => 'Signed in as';

  @override
  String get portalAuthUseDifferentAccount => 'Use a different account';

  @override
  String get portalAuthEmailRequired => 'Enter your email.';

  @override
  String get portalAuthEmailInvalid => 'Enter a valid email address.';

  @override
  String get portalAuthPasswordRequired => 'Enter your password.';

  @override
  String get portalAuthCodeRequired => 'Enter the 6-digit code.';

  @override
  String get portalAuthCodeInvalidLength => 'The code must be 6 digits.';

  @override
  String get portalAuthNoAccessTitle => 'No portal access';

  @override
  String get portalAuthNoAccessBody =>
      'This account is not authorized to use the portal. Sign out and use an approved account.';

  @override
  String get portalAuthAccessErrorTitle => 'Could not verify portal access';

  @override
  String get portalAuthAccessErrorBody =>
      'The server could not be reached. Check your connection and try again.';

  @override
+  @override
  String get curationUnavailable => "Curation service is not configured for this build.";
  @override
  String get curationLoadError => "Could not load curation proposals.";
  @override
  String get curationDetailError => "Could not load this proposal’s details.";
  @override
  String get curationRxStatus => "Prescription status";
  @override
  String get curationEquivalence => "Medicine equivalence";
  @override
  String get curationProposals => "Curation proposals";
  @override
  String get curationNewProposal => "New proposal";
  @override
  String get curationNoProposals => "No proposals found.";
  @override
  String get curationDraft => "Draft";
  @override
  String get curationSubmitted => "Submitted";
  @override
  String get curationApproved => "Approved";
  @override
  String get curationRejected => "Rejected";
  @override
  String get curationPublished => "Published";
  @override
  String get curationWithdrawn => "Withdrawn";
  @override
  String get curationProposedBy => "Proposed by";
  @override
  String get curationBundleVersion => "Bundle version";
  @override
  String get curationTitle => "Title (at least 3 characters)";
  @override
  String get curationRationale => "Rationale";
  @override
  String get curationAddItem => "Add item";
  @override
  String get curationItemType => "Change type";
  @override
  String get curationRxSet => "Set prescription status";
  @override
  String get curationExclude => "Exclude equivalence";
  @override
  String get curationPrefer => "Prefer brand";
  @override
  String get curationMatchKey => "Medicine / brand match key";
  @override
  String get curationValueJson => "Value (JSON object)";
  @override
  String get curationSourceUrl => "Source URL (required for this change)";
  @override
  String get curationDeleteItem => "Delete item";
  @override
  String get curationDeleteItemTitle => "Delete this draft item?";
  @override
  String get curationSaveError => "Could not save the curation change. Check permissions and try again.";
  @override
  String get curationStaleBase => "The proposal is based on an older release. Review the proposed bundle against the current release before publishing.";
  @override
  String get curationPayloadInvalid => "The resulting bundle does not pass validation and cannot be published.";
  @override
  String get curationItems => "Proposal items";
  @override
  String get curationNoItems => "Add at least one item before submitting.";
  @override
  String get curationProposedBundle => "Resulting bundle preview";
  @override
  String get curationSubmit => "Submit for review";
  @override
  String get curationWithdraw => "Withdraw proposal";
  @override
  String get curationWithdrawTitle => "Withdraw this proposal?";
  @override
  String get curationApproveTitle => "Approve this proposal?";
  @override
  String get curationRejectTitle => "Reject this proposal?";
  @override
  String get curationPublishTitle => "Publish this approved proposal?";
  @override
  String get curationReviewNoteRequired => "Review reason (required)";
  @override
  String get curationReviewNoteOptional => "Note (optional)";
  @override
  String get curationReviewApprove => "Approve";
  @override
  String get curationPublish => "Publish bundle";
  String get portalAuthAccessRetry => 'Try again';

  @override
  String get portalCancel => 'Cancel';
  @override
  String get portalConfirm => 'Confirm';
  @override
  String get directorySearchHint => 'Search pharmacies by name, address, or ID';
  @override
  String get directoryRefresh => 'Refresh directory';
  @override
  String get directoryUnavailable =>
      'The directory service is not configured for this build.';
  @override
  String get directoryLoadError => 'Could not load the pharmacy directory.';
  @override
  String get directoryRetry => 'Try again';
  @override
  String get directoryEmpty => 'No pharmacies match your search.';
  @override
  String get directoryResults => 'pharmacies';
  @override
  String get directoryLoadMore => 'Load more';
  @override
  String get directoryNoAddress => 'No address';
  @override
  String get directorySampleData => 'Sample data';
  @override
  String get directoryVerified => 'Verified';
  @override
  String get directoryPending => 'Not verified';
  @override
  String get directoryVerify => 'Verify';
  @override
  String get directoryUnverify => 'Remove verification';
  @override
  String get directoryVerifyTitle => 'Verify this pharmacy?';
  @override
  String get directoryUnverifyTitle => 'Remove pharmacy verification?';
  @override
  String get directoryReasonLabel => 'Reason (required)';
  @override
  String get directorySaveError =>
      'The change could not be saved. Refresh and try again.';

  @override
  String get approvalSearchHint => 'Search by pharmacist, phone, or pharmacy';
  @override
  String get approvalStatus => 'Request status';
  @override
  String get approvalPending => 'Pending';
  @override
  String get approvalNeedsInfo => 'Needs information';
  @override
  String get approvalDecided => 'Decided';
  @override
  String get approvalAll => 'All requests';
  @override
  String get approvalUnavailable =>
      'The approvals service is not configured for this build.';
  @override
  String get approvalLoadError => 'Could not load verification requests.';
  @override
  String get approvalEmpty => 'No requests match these filters.';
  @override
  String get approvalApproveTitle => 'Approve pharmacist';
  @override
  String get approvalRejectTitle => 'Reject request';
  @override
  String get approvalInfoTitle => 'Request more information';
  @override
  String get approvalPharmacyId => 'Pharmacy ID (required)';
  @override
  String get approvalNoteRequired => 'Review note (required)';
  @override
  String get approvalNoteOptional => 'Review note (optional)';
  @override
  String get approvalSaveError =>
      'The decision could not be saved. Refresh and try again.';
  @override
  String get approvalUnknownDate => 'Date unavailable';
  @override
  String get approvalUnknownPerson => 'Pharmacist';
  @override
  String get approvalLegacyRequest => 'Legacy request';
  @override
  String get approvalRequestInfo => 'Request information';
  @override
  String get approvalReject => 'Reject';
  @override
  String get approvalApprove => 'Approve';
  @override
  String get approvalApproved => 'Approved';
  @override
  String get approvalRejected => 'Rejected';
  @override
  String get approvalWithdrawn => 'Withdrawn';
  @override
  String get catalogueUnavailable =>
      "Catalogue service is not configured for this build.";
  @override
  String get catalogueLoadError => "Could not load catalogue data.";
  @override
  String get catalogueNoBuilds =>
      "No catalogue builds have been published yet.";
  @override
  String get catalogueBuild => "Catalogue build";
  @override
  String get catalogueVersion => "Version";
  @override
  String get catalogueRows => "Medicine rows";
  @override
  String get catalogueSchema => "Schema version";
  @override
  String get catalogueSource => "Source dataset";
  @override
  String get catalogueLicense => "Source licence";
  @override
  String get catalogueChecksum => "Checksum";
  @override
  String get catalogueQualityMetrics => "Quality metrics";
  @override
  String get catalogueNoMetrics =>
      "No quality metrics are available for this build.";
  @override
  String get catalogueNotMeasured => "Not measured";
  @override
  String get catalogueDenominator => "Rows checked";
  @override
  String get catalogueIssueQueue => "Catalogue issue queue";
  @override
  String get catalogueNewIssue => "New issue";
  @override
  String get catalogueMedicineId => "Medicine ID (required)";
  @override
  String get catalogueIssueType => "Issue type (required)";
  @override
  String get catalogueSeverity => "Severity";
  @override
  String get catalogueMinor => "Minor";
  @override
  String get catalogueModerate => "Moderate";
  @override
  String get catalogueMajor => "Major";
  @override
  String get catalogueNoteOptional => "Note (optional)";
  @override
  String get catalogueSaveError => "Could not save the catalogue change.";
  @override
  String get catalogueFilterStatus => "Filter by status";
  @override
  String get catalogueAllStatuses => "All statuses";
  @override
  String get catalogueOpen => "Open";
  @override
  String get catalogueTriaged => "Triaged";
  @override
  String get catalogueResolved => "Resolved";
  @override
  String get catalogueWontFix => "Won't fix";
  @override
  String get catalogueNoIssues => "No catalogue issues found.";
  @override
  String get catalogueNoMedicineId => "No medicine ID";
  @override
  String get catalogueAssignedTo => "Assigned to";
  @override
  String get catalogueMarkTriaged => "Mark as triaged";
  @override
  String get catalogueResolve => "Resolve";
}
