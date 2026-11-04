// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'وفرة';

  @override
  String get appTagline => 'لاقي دواءك القريب منك';

  @override
  String get commonRetry => 'إعادة المحاولة';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String get commonConfirm => 'تأكيد';

  @override
  String get commonSave => 'حفظ';

  @override
  String get commonClose => 'إغلاق';

  @override
  String get commonContinue => 'متابعة';

  @override
  String get commonSearch => 'بحث';

  @override
  String get commonClear => 'مسح';

  @override
  String get commonApply => 'تطبيق';

  @override
  String get commonDone => 'تم';

  @override
  String get commonOffline => 'أنت غير متصل. تُعرض البيانات المحفوظة.';

  @override
  String get commonUndo => 'تراجع';

  @override
  String get commonSeeAll => 'عرض الكل';

  @override
  String get commonOpenInMaps => 'افتح في خرائط جوجل';

  @override
  String get commonCall => 'اتصال';

  @override
  String commonKm(String distance) {
    return '$distance كم';
  }

  @override
  String get statusInStock => 'متوفر';

  @override
  String get statusLowStock => 'كمية قليلة';

  @override
  String get statusOutOfStock => 'غير متوفر';

  @override
  String get statusUnconfirmed => 'غير مؤكد';

  @override
  String get timeJustNow => 'الآن';

  @override
  String timeMinutesAgo(int count) {
    return 'منذ $count دقيقة';
  }

  @override
  String timeHoursAgo(int count) {
    return 'منذ $count ساعة';
  }

  @override
  String timeDaysAgo(int count) {
    return 'منذ $count يوم';
  }

  @override
  String get timeUnconfirmedHint => 'تم الإبلاغ منذ أكثر من ٢٤ ساعة';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navSearch => 'بحث';

  @override
  String get navPharmacies => 'الصيدليات';

  @override
  String get navUpdates => 'تحديثات';

  @override
  String get navProfile => 'حسابي';

  @override
  String get authWelcomeTitle => 'أهلاً بك في وفرة';

  @override
  String get authWelcomeSubtitle =>
      'سجّل الدخول للبحث عن الأدوية وتحديث توفرها.';

  @override
  String get authPhoneLabel => 'رقم الموبايل';

  @override
  String get authPhoneHint => '01xxxxxxxxx';

  @override
  String get authSendOtp => 'إرسال الرمز';

  @override
  String get authOtpTitle => 'أدخل الرمز';

  @override
  String authOtpSubtitle(String phone) {
    return 'أرسلنا رمزًا مكوّنًا من ٦ أرقام إلى $phone.';
  }

  @override
  String get authOtpLabel => 'رمز التحقق';

  @override
  String get authVerify => 'تحقق';

  @override
  String get authResend => 'إعادة إرسال الرمز';

  @override
  String get authChooseRole => 'اختر دورك';

  @override
  String get authRolePatient => 'مريض';

  @override
  String get authRolePharmacist => 'صيدلي';

  @override
  String get authLogout => 'تسجيل الخروج';

  @override
  String get authPhoneRequired => 'أدخل رقم هاتفك المحمول';

  @override
  String get authInvalidPhone => 'أدخل رقم موبايل مصري صحيح';

  @override
  String get authInvalidOtp => 'أدخل الرمز المكوّن من ٦ أرقام';

  @override
  String get authOtpSent => 'تم إرسال الرمز. للتجربة استخدم 123456.';

  @override
  String get authVerificationPending => 'التحقق قيد المراجعة';

  @override
  String get searchTitle => 'ابحث عن دواء';

  @override
  String get searchHint => 'اسم الدواء أو المادة الفعّالة';

  @override
  String get searchRecent => 'عمليات البحث الأخيرة';

  @override
  String get searchClearRecent => 'مسح';

  @override
  String get searchNoRecent => 'لا توجد عمليات بحث حديثة';

  @override
  String get searchNoResults => 'لا يوجد دواء مطابق';

  @override
  String get searchNoResultsHint => 'جرّب المادة الفعّالة أو تحقق من الكتابة.';

  @override
  String get searchFilterInStock => 'المتوفر فقط';

  @override
  String get searchFilterOpenNow => 'المفتوح الآن';

  @override
  String get medicineDetailsTitle => 'تفاصيل الدواء';

  @override
  String get medicineActiveIngredient => 'المادة الفعّالة';

  @override
  String get medicineStrength => 'التركيز';

  @override
  String get medicineForm => 'الشكل الدوائي';

  @override
  String get medicinePrescriptionOnly => 'بوصفة طبية';

  @override
  String get medicineRxUnknown => 'اسأل الصيدلي';

  @override
  String get medicineDescription => 'الوصف';

  @override
  String get medicineAvailableAt => 'متوفر في';

  @override
  String medicineStockCount(int count) {
    return 'متوفر في $count صيدليات';
  }

  @override
  String get medicineNoPharmacies => 'لم تُبلغ أي صيدلية عن هذا الدواء بعد.';

  @override
  String get medicineAlternatives => 'البدائل';

  @override
  String get medicineAlternativesHint =>
      'تشترك البدائل مع هذا المنتج في المادة الفعّالة، ويجب أن يكون لكليهما تركيز وشكل معروفان. لا يُعرض منتج بتركيز أو شكل غير معروف أبدًا. راجع طبيبك أو الصيدلي دائمًا.';

  @override
  String get medicineAlternativesNone =>
      'لا يوجد بديل بهذه المادة الفعّالة متوفر بالقرب منك.';

  @override
  String get medicineEquivalentsUnparsed =>
      'لا يمكن عرض البدائل لأن تركيز هذا المنتج أو شكله غير معروف.';

  @override
  String get medicineAskToVerify =>
      'تأكد دائمًا من طبيبك أو الصيدلي قبل الاستخدام.';

  @override
  String get formTablet => 'أقراص';

  @override
  String get formCapsule => 'كبسولات';

  @override
  String get formSyrup => 'شراب';

  @override
  String get formInjection => 'حقن';

  @override
  String get formCream => 'كريم';

  @override
  String get formDrops => 'قطرة';

  @override
  String get formInhaler => 'بخاخ';

  @override
  String get formOintment => 'مرهم';

  @override
  String get formSuppository => 'لبوس';

  @override
  String get formSachet => 'أكياس';

  @override
  String get pharmaciesTitle => 'الصيدليات';

  @override
  String get pharmaciesNearby => 'الصيدليات القريبة';

  @override
  String get pharmacyOpenNow => 'مفتوحة الآن';

  @override
  String get pharmacyClosed => 'مغلقة';

  @override
  String pharmacyOpenUntil(String time) {
    return 'مفتوحة حتى $time';
  }

  @override
  String pharmacyOpensAt(String time) {
    return 'تفتح في $time';
  }

  @override
  String pharmacyReliability(int percent) {
    return 'الموثوقية $percent٪';
  }

  @override
  String get pharmacyNew => 'جديدة';

  @override
  String get pharmacyDirections => 'الاتجاهات';

  @override
  String pharmacyLastUpdated(String relative) {
    return 'آخر تحديث $relative';
  }

  @override
  String get stockUpdateTitle => 'تحديث التوفر';

  @override
  String get stockUpdatePrompt => 'ما هو الوضع الحالي؟';

  @override
  String get stockUpdateInStock => 'متوفر';

  @override
  String get stockUpdateLowStock => 'الكمية قليلة';

  @override
  String get stockUpdateOutOfStock => 'غير متوفر';

  @override
  String get stockUpdateSubmitting => 'جارٍ الإرسال…';

  @override
  String get stockUpdateSuccess => 'شكرًا! تم نشر تحديثك.';

  @override
  String get updatesSelectPharmacy => 'اختر صيدليتك';

  @override
  String get updatesSelectMedicine => 'اختر دواء';

  @override
  String get updatesNoCurrentReport => 'لا يوجد تقرير بعد لهذا الدواء.';

  @override
  String get stockUpdateStaleNotice =>
      'يوجد تحديث أحدث بالفعل؛ تم تجاهل التحديث الأقدم.';

  @override
  String get twoTapInstruction => 'اضغط على نفس الاختيار مرة أخرى للتأكيد';

  @override
  String get profileTitle => 'حسابي';

  @override
  String get profileName => 'الاسم';

  @override
  String get profileLanguage => 'اللغة';

  @override
  String get profileTheme => 'المظهر';

  @override
  String profileSignedInAs(String phone) {
    return 'تم تسجيل الدخول كـ $phone';
  }

  @override
  String get themeModeSystem => 'تلقائي';

  @override
  String get themeModeLight => 'فاتح';

  @override
  String get themeModeDark => 'داكن';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get profileNotifications => 'الإشعارات';

  @override
  String get profileAbout => 'عن وفرة';

  @override
  String get profileContributions => 'المساهمات';

  @override
  String get profileMyReports => 'تقاريري عن التوفر';

  @override
  String get profileGuest => 'زائر';

  @override
  String get profileLogin => 'تسجيل الدخول';

  @override
  String get aboutTitle => 'عن التطبيق';

  @override
  String aboutVersion(String version) {
    return 'الإصدار $version';
  }

  @override
  String get aboutMockNotice =>
      'المرحلة الأولى تستخدم بيانات تجريبية واضحة (المدينة: كفر الزيات).';

  @override
  String get medicalNoticeTitle => 'تنبيه طبي';

  @override
  String get medicalNoticeBody =>
      'وفرة تساعدك في تحديد مكان توفر الدواء فقط، وليست نصيحة طبية ولا تغني عن الطبيب أو الصيدلي.';

  @override
  String get errorNetwork => 'لا يوجد اتصال بالإنترنت.';

  @override
  String get errorTimeout => 'انتهت مهلة الطلب. حاول مرة أخرى.';

  @override
  String get errorUnauthorized => 'يرجى تسجيل الدخول مرة أخرى.';

  @override
  String get errorNotFound => 'لم نتمكن من العثور على ما تبحث عنه.';

  @override
  String get errorServer => 'حدث خطأ من جانبنا.';

  @override
  String get errorUnknown => 'حدث خطأ ما.';

  @override
  String get errorValidation => 'يرجى التحقق من المدخلات.';

  @override
  String get comingSoonTitle => 'قريبًا';

  @override
  String get comingSoonBody => 'هذا القسم جزء من خطوة لاحقة في المرحلة الأولى.';

  @override
  String get onboardingTitle1 => 'اعثر على الدواء القريب منك';

  @override
  String get onboardingBody1 =>
      'ابحث عن أي دواء واعرف الصيدليات التي يتوفر بها حول كفر الزيات.';

  @override
  String get onboardingTitle2 => 'اعرف أنه متوفر';

  @override
  String get onboardingBody2 =>
      'يبقي الصيادلة حالة التوفر محدّثة، فتعرف قبل أن تذهب.';

  @override
  String get onboardingTitle3 => 'بديل آمن';

  @override
  String get onboardingBody3 =>
      'عندما يكون الدواء غير متوفر، تقترح وفرة فقط البدائل المطابقة في المادة الفعّالة والتركيز والشكل.';

  @override
  String get onboardingSkip => 'تخطّي';

  @override
  String get onboardingGetStarted => 'ابدأ الآن';

  @override
  String get authOtpDevHint => 'نسخة تطويرية: استخدم الرمز 123456.';

  @override
  String get authPrivacyPrefix => 'بالمتابعة فإنك توافق على';

  @override
  String get authPrivacyLink => 'سياسة الخصوصية';

  @override
  String get authWrongOtp => 'هذا الرمز غير صحيح. حاول مرة أخرى.';

  @override
  String get authOtpResent => 'تم إرسال رمز جديد.';

  @override
  String get authChangeNumber => 'تغيير الرقم';

  @override
  String authResendIn(int seconds) {
    return 'إعادة الإرسال خلال $seconds ثانية';
  }

  @override
  String get authSignOut => 'تسجيل الخروج';

  @override
  String get roleTitle => 'كيف ستستخدم وفرة؟';

  @override
  String get roleSubtitle =>
      'اختر نوع الحساب المناسب لك. لكل حساب دور واحد فقط.';

  @override
  String get rolePatientTitle => 'أبحث عن دواء';

  @override
  String get rolePatientDescription =>
      'ابحث عمّا هو متوفر في الصيدليات القريبة منك.';

  @override
  String get rolePharmacistTitle => 'أعمل في صيدلية';

  @override
  String get rolePharmacistDescription =>
      'أبقِ حالة التوفر في صيدليتك محدّثة للمرضى.';

  @override
  String get verificationPendingTitle => 'التحقق قيد المراجعة';

  @override
  String get verificationPendingBody =>
      'شكرًا لتسجيل صيدليتك. سيتحقق أحد المشرفين من ترخيصك قبل نشر تحديثاتك.';

  @override
  String get verificationStep1 => 'استلمنا بيانات صيدليتك.';

  @override
  String get verificationStep2 =>
      'يراجع أحد المشرفين ترخيصك، عادة خلال يوم عمل واحد.';

  @override
  String get verificationStep3 => 'بعد التحقق يمكنك نشر تحديثات التوفر.';

  @override
  String get verificationSimulateDev => 'محاكاة الموافقة (تطوير)';

  @override
  String get profileDataAndPrivacy => 'البيانات والخصوصية';

  @override
  String get profileDeleteAccount => 'حذف الحساب';

  @override
  String get profileDeleteAccountTitle => 'حذف الحساب؟';

  @override
  String get profileDeleteAccountBody =>
      'سيؤدي هذا إلى مسح جلستك وكل البيانات المحلية على هذا الجهاز. الحذف من الخادم غير متاح في المرحلة الأولى.';

  @override
  String get commonDelete => 'حذف';

  @override
  String get commonDirections => 'الاتجاهات';

  @override
  String freshnessConfirmed(Object relative) {
    return 'تم التأكيد $relative';
  }

  @override
  String get altSameIngredient => 'نفس المادة الفعّالة';

  @override
  String medicineInStockAtPharmacies(Object count) {
    return 'متوفر في $count صيدليات';
  }

  @override
  String get medicineFind => 'ابحث عنه';

  @override
  String get homeCommonMedicines => 'أدوية شائعة';

  @override
  String get homeSafetyHint =>
      'حالة التوفر تُبلَّغ من الصيدليات المجاورة. أكّد التوفر مع الصيدلية قبل الذهاب.';

  @override
  String get searchByIngredient => 'ابحث بالمادة الفعّالة';

  @override
  String get searchSuggestions => 'اقتراحات';

  @override
  String get searchNoReport => 'لا يوجد بلاغ بعد';

  @override
  String get searchBarcodeTooltip => 'امسح الباركود';

  @override
  String get filterInStock => 'متوفر';

  @override
  String get filterNearest => 'الأقرب';

  @override
  String get filterOpenNow => 'مفتوح الآن';

  @override
  String get sectionNearestWithStock => 'الأقرب المتوفر لديه';

  @override
  String get sectionUnconfirmedReports => 'بلاغات غير مؤكدة';

  @override
  String get sectionUnconfirmedHint => 'أقدم من 24 ساعة. تأكّد قبل الذهاب.';

  @override
  String get statusNeedsCheck => 'بحاجة لتحقق';

  @override
  String get sectionNeedsCheckReports => 'بلاغات بحاجة لتحقق';

  @override
  String get sectionNeedsCheckHint =>
      'أبلغ أحد المرضى عن مشكلة. تحقق قبل الذهاب.';

  @override
  String medicineInStockAtPharmaciesNeedsCheck(int count, int needsCheck) {
    return 'متوفر في $count صيدليات ($needsCheck بحاجة لتحقق)';
  }

  @override
  String medicineNeedsCheckCount(int count) {
    return '$count بحاجة لتحقق';
  }

  @override
  String get pharmacyInStockHere => 'متوفر هنا';

  @override
  String get pharmacyInStockHereEmpty => 'لا يوجد دواء مؤكد التوفر هنا بعد.';

  @override
  String get searchViewList => 'قائمة';

  @override
  String get searchViewMap => 'خريطة';

  @override
  String get searchViewMapNote => 'الخريطة التفاعلية تُفتح في خرائط جوجل.';

  @override
  String get medicineReferencePrice => 'السعر المرجعي';

  @override
  String get medicineReferencePriceCaption => 'سعر مرجعي فقط وقد يكون تغيّر.';

  @override
  String get medicineNotAvailableNearby => 'غير متوفر في مكان قريب.';

  @override
  String medicineOutSummaryInStock(Object count) {
    return '$count بدائل متوفرة.';
  }

  @override
  String get medicineSetRestockAlert => 'اضبط تنبيه التوفر';

  @override
  String get medicineAlertMeWhenBack => 'نبّهني عند التوفر';

  @override
  String get restockAlertSet => 'سننبّهك عندما يتوفر هذا الدواء.';

  @override
  String get restockAlertCleared => 'تم إلغاء تنبيه التوفر.';

  @override
  String get medicineEquivalentsTitle => 'بدائل متوفرة';

  @override
  String get medicineDataAndSources => 'البيانات والمصادر';

  @override
  String get aboutDataTitle => 'ماذا ترى';

  @override
  String get aboutDataDescription =>
      'تظهر أولًا البلاغات المؤكدة من الصيدلي. البلاغات الأقدم من 24 ساعة تُعلَّم على أنها غير مؤكدة.';

  @override
  String get aboutDatasetCredit =>
      'بيانات الأدوية: قاعدة بيانات الأدوية المصرية (CC0).';

  @override
  String aboutDatasetUpdated(String date) {
    return 'تحديث البيانات: $date';
  }

  @override
  String get aboutDatasetSource => 'عرض مصدر البيانات';

  @override
  String get aboutDatasetDisclaimer =>
      'الأسعار المرجعية معروضة للمعلومات فقط وقد تكون تغيّرت. تأكّد مع الصيدلي وهيئة الدواء المصرية.';

  @override
  String get pharmacyDetailsTitle => 'تفاصيل الصيدلية';

  @override
  String get pharmacyReportWrongStock => 'بلّغ عن توفر خاطئ';

  @override
  String get pharmacyFindMedicineHere => 'ابحث عن دواء هنا';

  @override
  String get pharmacyFindMedicineHint => 'اكتب اسم الدواء';

  @override
  String get pharmacyFindMedicinePrompt =>
      'ابحث عن دواء لمعرفة التوفر المسجّل هنا أو لتصحيحه.';

  @override
  String get pharmacyNoMedicinesFound => 'لا يوجد دواء مطابق';

  @override
  String get reportSheetTitle => 'بلّغ عن توفر خاطئ';

  @override
  String reportSheetSubtitle(String medicine, String pharmacy) {
    return 'أخبرنا بالتوفر الحقيقي لـ $medicine في $pharmacy.';
  }

  @override
  String get reportSheetStatusPrompt => 'الحالة الحالية';

  @override
  String get reportSheetNoteLabel => 'ملاحظة (اختياري)';

  @override
  String get reportSheetNoteHint => 'مثال: سألت الصيدلي اليوم.';

  @override
  String get reportSheetSubmit => 'إرسال البلاغ';

  @override
  String get reportSheetSubmitted => 'شكرًا! بلاغك يساعد في تحديث التوفر.';

  @override
  String get reportSheetPatientNotice =>
      'يظهر بلاغك كبلاغ مريض وتراجعه الصيدليات.';

  @override
  String get reportSheetReasonPrompt => 'ماذا وجدت؟';

  @override
  String get reportReasonNotThere => 'غير موجود';

  @override
  String get reportReasonWrongItem => 'صنف مختلف';

  @override
  String get reportReasonClosed => 'مغلق';

  @override
  String get reportSheetPrivacyHint => 'لا تُدرج بيانات شخصية.';

  @override
  String get reportSheetThanksTitle => 'شكرًا لتنبيهك';

  @override
  String get reportSheetThanksBody => 'سنطلب من الصيدلية تأكيد التوفر.';

  @override
  String get reportSheetLimitReached => 'لقد أبلغت عن هذا اليوم. حاول غدًا.';

  @override
  String get navAlerts => 'التنبيهات';

  @override
  String get alertsPermissionTitle => 'ابقَ على اطلاع';

  @override
  String get alertsPermissionBody => 'ننبّهك فقط عن الأدوية التي تتابعها.';

  @override
  String get alertsPermissionAllow => 'السماح بالتنبيهات';

  @override
  String get alertsPermissionNotNow => 'ليس الآن';

  @override
  String get alertsPermissionDeniedHint =>
      'التنبيهات متوقفة. ستظهر التنبيهات الجديدة هنا في هذا التبويب.';

  @override
  String get alertsPermissionEnable => 'تفعيل التنبيهات';

  @override
  String get alertsFollowingTitle => 'الأدوية التي تتابعها';

  @override
  String get alertsSheetBody =>
      'سننبّهك عند توفر هذا الدواء في صيدلية قريبة منك.';

  @override
  String get alertsRadiusLabel => 'نطاق التنبيه';

  @override
  String alertsRadiusKm(String km) {
    return '$km كم';
  }

  @override
  String alertsRadiusSummary(String radius) {
    return 'خلال $radius';
  }

  @override
  String get alertsMockLimitation =>
      'في هذه المرحلة التجريبية، تعمل التنبيهات فقط مع تغييرات التوفر المُسجّلة على هذا الجهاز.';

  @override
  String get alertsFollow => 'متابعة';

  @override
  String get alertsUpdate => 'تحديث';

  @override
  String get alertsUnfollow => 'إلغاء المتابعة';

  @override
  String get alertsEdit => 'تعديل';

  @override
  String get alertsDelete => 'حذف';

  @override
  String alertsRemoved(String name) {
    return 'تمت إزالة $name من تنبيهاتك.';
  }

  @override
  String get alertsRecentTitle => 'أحدث التنبيهات';

  @override
  String get alertsClearRecent => 'مسح';

  @override
  String get alertsRecentEmpty => 'لا توجد تنبيهات بعد. ستظهر هنا.';

  @override
  String alertsAlert(String medicine, String pharmacy) {
    return 'دواء $medicine متوفر الآن في $pharmacy.';
  }

  @override
  String get alertsNotificationTitle => 'عاد للتوفر';

  @override
  String get alertsDevRecheck => 'تحقّق الآن (تجريبي)';

  @override
  String get alertsEmptyTitle => 'لا توجد أدوية متابَعة بعد';

  @override
  String get alertsEmptyBody => 'تابع دواءً لتصلك تنبيهات عند توفره قريبًا.';

  @override
  String get alertsFindMedicine => 'ابحث عن دواء';

  @override
  String get savedTitle => 'المحفوظات';

  @override
  String get savedSegmentMedicines => 'الأدوية';

  @override
  String get savedSegmentPharmacies => 'الصيدليات';

  @override
  String get savedEmptyMedicines => 'لا توجد أدوية محفوظة';

  @override
  String get savedEmptyPharmacies => 'لا توجد صيدليات محفوظة';

  @override
  String get savedEmptyHint => 'اضغط على القلب بجانب دواء أو صيدلية لحفظه هنا.';

  @override
  String get savedAdd => 'حفظ';

  @override
  String get savedRemove => 'إزالة من المحفوظات';

  @override
  String get profileSaved => 'المحفوظات';

  @override
  String get profileBarcodeLinks => 'روابط الباركود';

  @override
  String get barcodeScanHint =>
      'وجّه الكاميرا نحو الباركود الموجود على العلبة.';

  @override
  String get barcodeTorchOn => 'تشغيل الضوء';

  @override
  String get barcodeTorchOff => 'إطفاء الضوء';

  @override
  String get barcodeClose => 'إغلاق الماسح';

  @override
  String get barcodeFoundAnnounce => 'تم العثور على الباركود';

  @override
  String get barcodeNotRecognisedAnnounce => 'باركود غير معروف';

  @override
  String get barcodePermissionTitle => 'استخدم الكاميرا للمسح';

  @override
  String get barcodePermissionBody =>
      'تُستخدم الكاميرا لقراءة الباركود فقط. لا يتم حفظ أو إرسال أي شيء.';

  @override
  String get barcodePermissionDeniedHint =>
      'الوصول إلى الكاميرا متوقف. فعّله من إعدادات هاتفك للمسح، أو اكتب الباركود بالأسفل.';

  @override
  String get barcodePermissionAllow => 'السماح بالكاميرا';

  @override
  String get barcodePermissionEnable => 'فتح الإعدادات';

  @override
  String get barcodeCameraErrorTitle => 'الكاميرا غير متاحة';

  @override
  String get barcodeCameraErrorBody =>
      'تعذّر تشغيل الكاميرا. اكتب الباركود بالأسفل بدلاً من ذلك.';

  @override
  String get barcodeManualLabel => 'أدخل الباركود';

  @override
  String get barcodeManualPlaceholder => 'من ٨ إلى ١٤ رقمًا';

  @override
  String get barcodeManualHint =>
      'يمكنك دائمًا كتابة الرقم المطبوع أسفل الباركود.';

  @override
  String get barcodeManualSubmit => 'بحث';

  @override
  String get barcodeManualInvalid => 'أدخل من ٨ إلى ١٤ رقمًا.';

  @override
  String get barcodeUnknownTitle => 'باركود غير معروف.';

  @override
  String get barcodeUnknownBody =>
      'هذا الباركود غير مرتبط بأي دواء بعد. ابحث بالاسم، أو اربطه بدواء بنفسك.';

  @override
  String get barcodeSearchByName => 'البحث بالاسم';

  @override
  String get barcodeLinkAction => 'ربط هذا الباركود بدواء';

  @override
  String get barcodeLinkTitle => 'ربط الباركود';

  @override
  String get barcodeLinkSearchHint => 'ابحث عن الدواء المكتوب على العلبة';

  @override
  String get barcodeConfirmNotice =>
      'تأكد من أنه يطابق العلبة. يُحفظ الربط على هذا الجهاز فقط.';

  @override
  String barcodeLinkReplaces(String medicine) {
    return 'سيؤدي هذا إلى استبدال الربط الحالي بـ $medicine.';
  }

  @override
  String get barcodeSaveLink => 'حفظ الربط';

  @override
  String get barcodeLinkChange => 'اختيار دواء آخر';

  @override
  String barcodeLinkSaved(String medicine) {
    return 'تم الربط بـ $medicine.';
  }

  @override
  String get barcodePackSize => 'حجم العبوة';

  @override
  String get barcodePersonalNote =>
      'هذه الروابط شخصية ومحفوظة على هذا الجهاز فقط، وليست موثّقة من صيدلية.';

  @override
  String get barcodeLinksTitle => 'روابط الباركود';

  @override
  String get barcodeLinksEmpty => 'لا توجد روابط باركود بعد';

  @override
  String get barcodeLinksEmptyHint =>
      'امسح باركود ثم اربطه بدواء للعثور عليه أسرع في المرة القادمة.';

  @override
  String get barcodeLinkRemove => 'إزالة الربط';

  @override
  String get barcodeLinkRemoved => 'تمت إزالة الربط.';

  @override
  String get barcodeLinkedByYou => 'مرتبط بواسطتك';

  @override
  String get portalMyPharmacy => 'صيدليتي';

  @override
  String get portalNoPharmacyTitle => 'لا توجد صيدلية مرتبطة';

  @override
  String get portalNoPharmacyBody =>
      'تعذّر مطابقة حسابك مع صيدلية. سجّل الدخول مرة أخرى أو تواصل مع الدعم.';

  @override
  String get portalStockSearchHint => 'ابحث عن دواء لتحديثه';

  @override
  String get portalOfflineBanner =>
      'أنت غير متصل. تُحفظ التحديثات وتُرسَل عند عودة الاتصال.';

  @override
  String get portalPendingSync => 'في انتظار المزامنة';

  @override
  String get portalConfirmCorrect => 'تأكيد أنه ما زال صحيحًا';

  @override
  String get portalConfirmedStill => 'تم تأكيد أنه ما زال صحيحًا.';

  @override
  String portalUpdatedTo(String status) {
    return 'تم التحديث إلى $status.';
  }

  @override
  String get portalSameStatus => 'الحالة محدّدة بالفعل بهذه القيمة.';

  @override
  String get portalUpdateFailed => 'تعذّر حفظ التحديث. حاول مرة أخرى.';

  @override
  String get portalOlderDropped =>
      'لم يُرسَل تحديث أقدم لأن تحديثًا أحدث استبدله.';

  @override
  String get portalSynced => 'تم إرسال التحديثات.';

  @override
  String get portalSimulateOffline => 'محاكاة عدم الاتصال (تجريبي)';

  @override
  String get portalOpenReports => 'بحاجة إلى تحقّق';

  @override
  String get portalOpenHours => 'ساعات العمل';

  @override
  String get portalUpdatedRecently => 'حُدِّثت مؤخرًا';

  @override
  String get portalNoRecentItems => 'لا توجد عناصر حديثة بعد.';

  @override
  String get portalNoUpdatesYet => 'لا توجد تحديثات اليوم بعد.';

  @override
  String get portalReportsTitle => 'بحاجة إلى تحقّق';

  @override
  String get portalReportsEmptyTitle => 'لا توجد بلاغات مفتوحة';

  @override
  String get portalReportsEmptyBody => 'ستظهر بلاغات المرضى هنا.';

  @override
  String get portalReportsOnlyHere =>
      'تظهر البلاغات لصيدليتك فقط. لا تُشارَك بيانات المرضى أبدًا.';

  @override
  String get portalConfirmStock => 'تأكيد التوفر';

  @override
  String get portalFixStock => 'تصحيح التوفر';

  @override
  String get portalChooseStatus => 'اختر الحالة الصحيحة';

  @override
  String get portalReportResolved => 'تمت معالجة البلاغ.';

  @override
  String portalReportReason(String reason) {
    return 'أُبلغ عنه بأنه: $reason';
  }

  @override
  String portalReportNote(String note) {
    return 'ملاحظة: $note';
  }

  @override
  String get portalHoursTitle => 'ساعات العمل';

  @override
  String get weekdayMon => 'الاثنين';

  @override
  String get weekdayTue => 'الثلاثاء';

  @override
  String get weekdayWed => 'الأربعاء';

  @override
  String get weekdayThu => 'الخميس';

  @override
  String get weekdayFri => 'الجمعة';

  @override
  String get weekdaySat => 'السبت';

  @override
  String get weekdaySun => 'الأحد';

  @override
  String get hoursOpen => 'مفتوح';

  @override
  String get hoursClosed => 'مغلق';

  @override
  String get hoursOpenTime => 'وقت الفتح';

  @override
  String get hoursCloseTime => 'وقت الإغلاق';

  @override
  String get hoursAddPeriod => 'إضافة فترة أخرى';

  @override
  String get hoursRemovePeriod => 'حذف الفترة';

  @override
  String get hoursNightDuty => 'المناوبة الليلية';

  @override
  String get hoursNightDutyHint => 'أستقبل الحالات العاجلة بعد ساعات العمل.';

  @override
  String get hoursPermanentlyClosed => 'مغلق نهائيًا';

  @override
  String get hoursSave => 'حفظ الساعات';

  @override
  String get hoursSaved => 'تم حفظ ساعات العمل.';

  @override
  String get hoursUnsavedTitle => 'تجاهل التغييرات؟';

  @override
  String get hoursUnsavedBody => 'لديك ساعات عمل غير محفوظة.';

  @override
  String get hoursKeepEditing => 'متابعة التعديل';

  @override
  String get hoursDiscard => 'تجاهل';

  @override
  String get hoursErrorEqual => 'أحد الأيام له نفس وقت الفتح والإغلاق.';

  @override
  String get hoursErrorOverlap => 'هناك فترتان متداخلتان في اليوم نفسه.';

  @override
  String get hoursErrorAllClosed =>
      'كل الأيام مغلقة. فعّل \"مغلق نهائيًا\" للتأكيد.';

  @override
  String get commonVerified => 'موثّق';

  @override
  String get commonVerifiedTooltip => 'صيدلية موثّقة';

  @override
  String ratingStarsLabel(String rating, int max) {
    return 'التقييم $rating من $max';
  }

  @override
  String ratingReviews(int count) {
    return '$count تقييم';
  }

  @override
  String get galleryTitle => 'نظام التصميم';

  @override
  String get galleryControlsTheme => 'المظهر';

  @override
  String get galleryControlsDirection => 'الاتجاه';

  @override
  String get galleryControlsScale => 'حجم النص';

  @override
  String get galleryLight => 'فاتح';

  @override
  String get galleryDark => 'داكن';

  @override
  String get galleryLtr => 'من اليسار لليمين';

  @override
  String get galleryRtl => 'من اليمين لليسار';

  @override
  String get skeletonLoading => 'جارٍ التحميل…';

  @override
  String get medicineRelatedAlternativesTitle =>
      'نفس المادة الفعالة، لكن بجرعة أو شكل مختلف. اسأل صيدليك.';
}
