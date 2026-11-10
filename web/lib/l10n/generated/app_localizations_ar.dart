// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get portalAppTitle => 'إدارة وفرا';

  @override
  String get portalAppTagline => 'بوابة العمليات';

  @override
  String get portalNavLogin => 'تسجيل الدخول';

  @override
  String get portalNavApprovals => 'اعتماد الصيدليات';

  @override
  String get portalNavDirectory => 'دليل الصيدليات';

  @override
  String get portalNavCatalogue => 'جودة دليل الأدوية';

  @override
  String get portalNavRxStatus => 'حالة الوصفات';

  @override
  String get portalNavEquivalence => 'مراجعة التكافؤ';

  @override
  String get portalNavDashboard => 'لوحة النقص';

  @override
  String get portalNavExport => 'التصدير';

  @override
  String get portalNavAudit => 'سجل التدقيق';

  @override
  String get portalNavStaff => 'الموظفون والأدوار';

  @override
  String get portalNotImplemented => 'لم يتم تنفيذه بعد';

  @override
  String get portalNotImplementedBody =>
      'هذه الصفحة جزء من البوابة المخططة وسيتم تنفيذها في مرحلة لاحقة.';

  @override
  String get portalLanguage => 'اللغة';

  @override
  String get portalLanguageEnglish => 'English';

  @override
  String get portalLanguageArabic => 'العربية';

  @override
  String get portalMenu => 'القائمة';

  @override
  String get portalPreviewBanner =>
      'نسخة تجريبية للواجهة — لا يوجد اتصال بالخادم في هذا الإصدار.';
}
