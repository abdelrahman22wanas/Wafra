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
}
