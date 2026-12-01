// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get portalAppTitle => 'إدارة وفرة';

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

  @override
  String get portalAuthSignInTitle => 'تسجيل الدخول إلى إدارة وفرا';

  @override
  String get portalAuthSignInSubtitle =>
      'استخدم حساب العمل المعتمد. الحسابات بالدعوة فقط.';

  @override
  String get portalAuthEmail => 'البريد الإلكتروني';

  @override
  String get portalAuthPassword => 'كلمة المرور';

  @override
  String get portalAuthSignIn => 'تسجيل الدخول';

  @override
  String get portalAuthSigningIn => 'جارٍ تسجيل الدخول…';

  @override
  String get portalAuthInvalidCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة.';

  @override
  String get portalAuthInvalidCode =>
      'رمز التحقق غير صحيح. تحقق من الوقت في جهازك وحاول مرة أخرى.';

  @override
  String get portalAuthGenericError => 'تعذّر إكمال الطلب. حاول مرة أخرى.';

  @override
  String get portalAuthInviteOnly =>
      'لا يوجد تسجيل عام. تُنشأ الحسابات بدعوة من مالك البوابة.';

  @override
  String get portalAuthSignOut => 'تسجيل الخروج';

  @override
  String get portalAuthSignedOut => 'تم تسجيل الخروج.';

  @override
  String get portalAuthIdleSignedOut =>
      'تم تسجيل الخروج بعد 30 دقيقة من عدم النشاط.';

  @override
  String get portalAuthSessionExpired =>
      'انتهت الجلسة بعد 8 ساعات. سجّل الدخول مرة أخرى.';

  @override
  String get portalAuthSessionUnverifiable =>
      'تعذّر التحقق من الجلسة. سجّل الدخول مرة أخرى.';

  @override
  String get portalAuthSetupTitle => 'إعداد البوابة مطلوب';

  @override
  String get portalAuthSetupBody =>
      'لم يتم تمرير عنوان Supabase أو المفتاح القابل للنشر عند البناء. لن تُجرى أي اتصالات شبكية حتى يتم ضبطهما.';

  @override
  String get portalAuthSetupMissingUrl => 'SUPABASE_URL غير مضبوط.';

  @override
  String get portalAuthSetupInvalidUrl =>
      'SUPABASE_URL يجب أن يكون رابط http أو https صالحًا.';

  @override
  String get portalAuthSetupMissingKey => 'SUPABASE_PUBLISHABLE_KEY غير مضبوط.';

  @override
  String get portalAuthSetupNoServiceKey =>
      'استخدم المفتاح القابل للنشر فقط. لا تضع مفتاح service_role في المتصفح أو في المستودع.';

  @override
  String get portalAuthSetupClientUnavailable =>
      'تعذّر تهيئة عميل المصادقة. تحقق من العنوان والمفتاح القابل للنشر.';

  @override
  String get portalAuthSetupCommandLabel => 'شغّل من مجلد web:';

  @override
  String get portalAuthTotpEnrollTitle => 'إعداد التحقق بخطوتين';

  @override
  String get portalAuthTotpEnrollBody =>
      'امسح رمز QR بتطبيق المصادقة، ثم أدخل الرمز المكوّن من 6 أرقام.';

  @override
  String get portalAuthTotpPreparing => 'جارٍ تجهيز المصادقة…';

  @override
  String get portalAuthTotpSecretLabel => 'أو أدخل هذا المفتاح يدويًا';

  @override
  String get portalAuthTotpSecretHint =>
      'احتفظ بهذا المفتاح خاصًا. لا تشاركه مع أي شخص.';

  @override
  String get portalAuthTotpQrLabel => 'رمز QR لتطبيق المصادقة';

  @override
  String get portalAuthTotpCode => 'رمز التحقق';

  @override
  String get portalAuthTotpVerify => 'تحقق';

  @override
  String get portalAuthTotpVerifying => 'جارٍ التحقق…';

  @override
  String get portalAuthTotpEnrollmentFailed => 'تعذّر بدء إعداد المصادقة.';

  @override
  String get portalAuthTotpRetry => 'إعادة المحاولة';

  @override
  String get portalAuthTotpChallengeTitle => 'التحقق بخطوتين';

  @override
  String get portalAuthTotpChallengeBody =>
      'أدخل الرمز المكوّن من 6 أرقام من تطبيق المصادقة.';

  @override
  String get portalAuthIdleWarningTitle => 'ستنتهي الجلسة قريبًا';

  @override
  String get portalAuthIdleWarningBody =>
      'لم يكن هناك نشاط لمدة 25 دقيقة. سيتم تسجيل الخروج تلقائيًا بعد 5 دقائق.';

  @override
  String get portalAuthStaySignedIn => 'متابعة الجلسة';

  @override
  String get portalAuthStarting => 'جارٍ التحقق من الجلسة…';

  @override
  String get portalAuthSignedInAs => 'مسجّل الدخول باسم';

  @override
  String get portalAuthUseDifferentAccount => 'استخدام حساب آخر';

  @override
  String get portalAuthEmailRequired => 'أدخل البريد الإلكتروني.';

  @override
  String get portalAuthEmailInvalid => 'أدخل بريدًا إلكترونيًا صالحًا.';

  @override
  String get portalAuthPasswordRequired => 'أدخل كلمة المرور.';

  @override
  String get portalAuthCodeRequired => 'أدخل الرمز المكوّن من 6 أرقام.';

  @override
  String get portalAuthCodeInvalidLength => 'يجب أن يتكون الرمز من 6 أرقام.';

  @override
  String get portalAuthNoAccessTitle => 'لا يمكن الوصول إلى البوابة';

  @override
  String get portalAuthNoAccessBody =>
      'هذا الحساب غير مصرّح له بالوصول إلى البوابة. سجّل الخروج واستخدم حسابًا معتمدًا.';

  @override
  String get portalAuthAccessErrorTitle => 'تعذّر التحقق من صلاحية الوصول';

  @override
  String get portalAuthAccessErrorBody =>
      'تعذّر الاتصال بالخادم. تحقق من الشبكة وحاول مرة أخرى.';

  @override
+  @override
  String get curationUnavailable => "خدمة المراجعة الدوائية غير مهيأة في هذا الإصدار.";
  @override
  String get curationLoadError => "تعذر تحميل مقترحات المراجعة الدوائية.";
  @override
  String get curationDetailError => "تعذر تحميل تفاصيل هذا المقترح.";
  @override
  String get curationRxStatus => "حالة الصرف";
  @override
  String get curationEquivalence => "تكافؤ الأدوية";
  @override
  String get curationProposals => "مقترحات المراجعة";
  @override
  String get curationNewProposal => "مقترح جديد";
  @override
  String get curationNoProposals => "لا توجد مقترحات.";
  @override
  String get curationDraft => "مسودة";
  @override
  String get curationSubmitted => "مُرسل للمراجعة";
  @override
  String get curationApproved => "مقبول";
  @override
  String get curationRejected => "مرفوض";
  @override
  String get curationPublished => "منشور";
  @override
  String get curationWithdrawn => "مسحوب";
  @override
  String get curationProposedBy => "قدمه";
  @override
  String get curationBundleVersion => "إصدار الحزمة";
  @override
  String get curationTitle => "العنوان (ثلاثة أحرف على الأقل)";
  @override
  String get curationRationale => "المبرر";
  @override
  String get curationAddItem => "إضافة عنصر";
  @override
  String get curationItemType => "نوع التغيير";
  @override
  String get curationRxSet => "تحديد حالة الصرف";
  @override
  String get curationExclude => "استثناء من التكافؤ";
  @override
  String get curationPrefer => "تفضيل علامة تجارية";
  @override
  String get curationMatchKey => "مفتاح مطابقة الدواء أو العلامة";
  @override
  String get curationValueJson => "القيمة (كائن JSON)";
  @override
  String get curationSourceUrl => "رابط المصدر (مطلوب لهذا التغيير)";
  @override
  String get curationDeleteItem => "حذف العنصر";
  @override
  String get curationDeleteItemTitle => "هل تريد حذف هذا العنصر من المسودة؟";
  @override
  String get curationSaveError => "تعذر حفظ تغيير المراجعة. تحقق من الصلاحيات وحاول مجدداً.";
  @override
  String get curationStaleBase => "يعتمد المقترح على إصدار أقدم. راجع الحزمة المقترحة مقارنة بالإصدار الحالي قبل النشر.";
  @override
  String get curationPayloadInvalid => "لم تجتز الحزمة الناتجة التحقق، ولا يمكن نشرها.";
  @override
  String get curationItems => "عناصر المقترح";
  @override
  String get curationNoItems => "أضف عنصراً واحداً على الأقل قبل الإرسال.";
  @override
  String get curationProposedBundle => "معاينة الحزمة الناتجة";
  @override
  String get curationSubmit => "إرسال للمراجعة";
  @override
  String get curationWithdraw => "سحب المقترح";
  @override
  String get curationWithdrawTitle => "هل تريد سحب هذا المقترح؟";
  @override
  String get curationApproveTitle => "هل تريد الموافقة على هذا المقترح؟";
  @override
  String get curationRejectTitle => "هل تريد رفض هذا المقترح؟";
  @override
  String get curationPublishTitle => "هل تريد نشر هذا المقترح المعتمد؟";
  @override
  String get curationReviewNoteRequired => "سبب المراجعة (مطلوب)";
  @override
  String get curationReviewNoteOptional => "ملاحظة (اختيارية)";
  @override
  String get curationReviewApprove => "موافقة";
  @override
  String get curationPublish => "نشر الحزمة";
  String get portalAuthAccessRetry => 'إعادة المحاولة';

  @override
  String get portalCancel => 'إلغاء';
  @override
  String get portalConfirm => 'تأكيد';
  @override
  String get directorySearchHint => 'ابحث بالاسم أو العنوان أو المعرّف';
  @override
  String get directoryRefresh => 'تحديث الدليل';
  @override
  String get directoryUnavailable => 'خدمة الدليل غير مهيأة في هذا الإصدار.';
  @override
  String get directoryLoadError => 'تعذر تحميل دليل الصيدليات.';
  @override
  String get directoryRetry => 'إعادة المحاولة';
  @override
  String get directoryEmpty => 'لا توجد صيدليات تطابق البحث.';
  @override
  String get directoryResults => 'صيدليات';
  @override
  String get directoryLoadMore => 'تحميل المزيد';
  @override
  String get directoryNoAddress => 'لا يوجد عنوان';
  @override
  String get directorySampleData => 'بيانات تجريبية';
  @override
  String get directoryVerified => 'تم التحقق';
  @override
  String get directoryPending => 'لم يتم التحقق';
  @override
  String get directoryVerify => 'تحقق';
  @override
  String get directoryUnverify => 'إلغاء التحقق';
  @override
  String get directoryVerifyTitle => 'هل تريد التحقق من هذه الصيدلية؟';
  @override
  String get directoryUnverifyTitle => 'هل تريد إلغاء التحقق من الصيدلية؟';
  @override
  String get directoryReasonLabel => 'السبب (مطلوب)';
  @override
  String get directorySaveError =>
      'تعذر حفظ التغيير. حدّث الصفحة وحاول مجدداً.';

  @override
  String get approvalSearchHint => 'ابحث باسم الصيدلي أو الهاتف أو الصيدلية';
  @override
  String get approvalStatus => 'حالة الطلب';
  @override
  String get approvalPending => 'قيد الانتظار';
  @override
  String get approvalNeedsInfo => 'بحاجة إلى معلومات';
  @override
  String get approvalDecided => 'تم البت فيه';
  @override
  String get approvalAll => 'كل الطلبات';
  @override
  String get approvalUnavailable => 'خدمة الموافقات غير مهيأة في هذا الإصدار.';
  @override
  String get approvalLoadError => 'تعذر تحميل طلبات التحقق.';
  @override
  String get approvalEmpty => 'لا توجد طلبات تطابق عوامل التصفية.';
  @override
  String get approvalApproveTitle => 'الموافقة على الصيدلي';
  @override
  String get approvalRejectTitle => 'رفض الطلب';
  @override
  String get approvalInfoTitle => 'طلب معلومات إضافية';
  @override
  String get approvalPharmacyId => 'معرّف الصيدلية (مطلوب)';
  @override
  String get approvalNoteRequired => 'ملاحظة المراجعة (مطلوبة)';
  @override
  String get approvalNoteOptional => 'ملاحظة المراجعة (اختيارية)';
  @override
  String get approvalSaveError => 'تعذر حفظ القرار. حدّث الصفحة وحاول مجدداً.';
  @override
  String get approvalUnknownDate => 'التاريخ غير متاح';
  @override
  String get approvalUnknownPerson => 'صيدلي';
  @override
  String get approvalLegacyRequest => 'طلب سابق';
  @override
  String get approvalRequestInfo => 'طلب معلومات';
  @override
  String get approvalReject => 'رفض';
  @override
  String get approvalApprove => 'موافقة';
  @override
  String get approvalApproved => 'تمت الموافقة';
  @override
  String get approvalRejected => 'مرفوض';
  @override
  String get approvalWithdrawn => 'تم سحب الطلب';
  @override
  String get catalogueUnavailable =>
      "خدمة الدليل الدوائي غير مهيأة في هذا الإصدار.";
  @override
  String get catalogueLoadError => "تعذر تحميل بيانات الدليل الدوائي.";
  @override
  String get catalogueNoBuilds => "لم يتم نشر أي إصدار من الدليل بعد.";
  @override
  String get catalogueBuild => "إصدار الدليل الدوائي";
  @override
  String get catalogueVersion => "الإصدار";
  @override
  String get catalogueRows => "عدد الأدوية";
  @override
  String get catalogueSchema => "إصدار المخطط";
  @override
  String get catalogueSource => "مصدر البيانات";
  @override
  String get catalogueLicense => "ترخيص المصدر";
  @override
  String get catalogueChecksum => "بصمة التحقق";
  @override
  String get catalogueQualityMetrics => "مقاييس الجودة";
  @override
  String get catalogueNoMetrics => "لا تتوفر مقاييس جودة لهذا الإصدار.";
  @override
  String get catalogueNotMeasured => "لم يتم القياس";
  @override
  String get catalogueDenominator => "الصفوف التي تم فحصها";
  @override
  String get catalogueIssueQueue => "قائمة مشكلات الدليل";
  @override
  String get catalogueNewIssue => "مشكلة جديدة";
  @override
  String get catalogueMedicineId => "معرّف الدواء (مطلوب)";
  @override
  String get catalogueIssueType => "نوع المشكلة (مطلوب)";
  @override
  String get catalogueSeverity => "الخطورة";
  @override
  String get catalogueMinor => "بسيطة";
  @override
  String get catalogueModerate => "متوسطة";
  @override
  String get catalogueMajor => "عالية";
  @override
  String get catalogueNoteOptional => "ملاحظة (اختيارية)";
  @override
  String get catalogueSaveError => "تعذر حفظ التغيير في الدليل.";
  @override
  String get catalogueFilterStatus => "تصفية حسب الحالة";
  @override
  String get catalogueAllStatuses => "كل الحالات";
  @override
  String get catalogueOpen => "مفتوحة";
  @override
  String get catalogueTriaged => "قيد المراجعة";
  @override
  String get catalogueResolved => "تم حلها";
  @override
  String get catalogueWontFix => "لن يتم إصلاحها";
  @override
  String get catalogueNoIssues => "لا توجد مشكلات في الدليل.";
  @override
  String get catalogueNoMedicineId => "لا يوجد معرّف للدواء";
  @override
  String get catalogueAssignedTo => "مسندة إلى";
  @override
  String get catalogueMarkTriaged => "وضعها قيد المراجعة";
  @override
  String get catalogueResolve => "حل المشكلة";
}
