// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'مصروفي';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navTransactions => 'العمليات';

  @override
  String get navBudgets => 'الميزانية';

  @override
  String get navReports => 'التقارير';

  @override
  String get settings => 'الإعدادات';

  @override
  String get balance => 'الرصيد الإجمالي';

  @override
  String get income => 'دخل';

  @override
  String get expense => 'مصروف';

  @override
  String get spending => 'المصاريف';

  @override
  String get thisMonth => 'هذا الشهر';

  @override
  String get recentTransactions => 'آخر العمليات';

  @override
  String get noTransactions => 'لا توجد عمليات بعد. اضغط + لإضافة أول عملية.';

  @override
  String get addTransaction => 'إضافة';

  @override
  String get amount => 'المبلغ';

  @override
  String get category => 'الفئة';

  @override
  String get note => 'ملاحظة (اختياري)';

  @override
  String get save => 'حفظ';

  @override
  String get repeat => 'تكرار';

  @override
  String get repeatNever => 'لا';

  @override
  String get repeatWeekly => 'أسبوعي';

  @override
  String get repeatMonthly => 'شهري';

  @override
  String get today => 'اليوم';

  @override
  String get budgetsEmpty => 'حدّد سقفاً شهرياً لفئة لتظهر هنا.';

  @override
  String get reportsEmpty => 'ستظهر الرسوم بعد إضافة بعض العمليات.';

  @override
  String get language => 'اللغة';

  @override
  String get theme => 'المظهر';

  @override
  String get themeSystem => 'حسب النظام';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get categories => 'الفئات';

  @override
  String get repeatingItems => 'العمليات المتكررة';

  @override
  String get exportCsv => 'تصدير إلى CSV';

  @override
  String get comingSoon => 'قريباً';

  @override
  String get catFood => 'طعام';

  @override
  String get catTransport => 'مواصلات';

  @override
  String get catBills => 'فواتير';

  @override
  String get catRent => 'إيجار';

  @override
  String get catShopping => 'تسوق';

  @override
  String get catHealth => 'صحة';

  @override
  String get catFun => 'ترفيه';

  @override
  String get catEducation => 'تعليم';

  @override
  String get catOther => 'أخرى';

  @override
  String get catSalary => 'راتب';

  @override
  String get catGift => 'هدية';

  @override
  String get catExtra => 'دخل إضافي';

  @override
  String get edit => 'تعديل';

  @override
  String get delete => 'حذف';

  @override
  String get deleted => 'تم الحذف';

  @override
  String get undo => 'تراجع';

  @override
  String get date => 'التاريخ';

  @override
  String get yesterday => 'أمس';

  @override
  String get search => 'ابحث في الملاحظات أو الفئات';

  @override
  String get allCategories => 'كل الفئات';

  @override
  String get noResults => 'لا يوجد شيء لهذا الشهر.';

  @override
  String get editTransaction => 'تعديل العملية';

  @override
  String get deleteConfirm => 'حذف هذه العملية؟';

  @override
  String get cancel => 'إلغاء';

  @override
  String get saved => 'تم الحفظ';

  @override
  String get setLimit => 'حدّد السقف الشهري';

  @override
  String get removeLimit => 'إزالة السقف';

  @override
  String get noLimit => 'بدون سقف';

  @override
  String spentOfLimit(String spent, String limit) {
    return '$spent من $limit';
  }

  @override
  String leftAmount(String amount) {
    return 'متبقٍ $amount';
  }

  @override
  String overAmount(String amount) {
    return 'تجاوز $amount';
  }

  @override
  String get budgetWarnings => 'تنبيهات الميزانية';

  @override
  String get budgetNearLimit => 'قريب من السقف';

  @override
  String get budgetOverLimit => 'تجاوز السقف';

  @override
  String get budgetsHint => 'اضغط على فئة لتحديد سقف شهري. يصلك تنبيه عند 80%.';

  @override
  String get limitAmount => 'السقف الشهري (\$)';

  @override
  String get repeatingEmpty =>
      'لا توجد عمليات متكررة. اختر أسبوعي أو شهري عند إضافة عملية.';

  @override
  String nextOn(String date) {
    return 'التالي: $date';
  }

  @override
  String get stopRepeating => 'إيقاف التكرار';

  @override
  String get stopRepeatingConfirm =>
      'إيقاف هذه العملية المتكررة؟ العمليات السابقة تبقى.';

  @override
  String get everyWeek => 'كل أسبوع';

  @override
  String get everyMonth => 'كل شهر';

  @override
  String get spendingByCategory => 'المصاريف حسب الفئة';

  @override
  String get lastSixMonths => 'الدخل والمصاريف، آخر 6 أشهر';

  @override
  String get exportEmpty => 'لا يوجد شيء للتصدير بعد.';

  @override
  String get exportFailed => 'تعذّر تصدير الملف.';

  @override
  String get noSpendingThisMonth => 'لا مصاريف هذا الشهر.';

  @override
  String get account => 'الحساب والمزامنة';

  @override
  String get accountSubtitleOff =>
      'سجّل الدخول لحفظ بياناتك في السحابة واستخدامها على أجهزة أخرى';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get password => 'كلمة المرور (6 أحرف أو أكثر)';

  @override
  String get logIn => 'تسجيل الدخول';

  @override
  String get createAccount => 'إنشاء حساب';

  @override
  String get haveAccount => 'لدي حساب';

  @override
  String get noAccount => 'أنا جديد، أنشئ حساباً';

  @override
  String get logOut => 'تسجيل الخروج';

  @override
  String get syncNow => 'زامن الآن';

  @override
  String get syncing => 'جارٍ المزامنة...';

  @override
  String syncedAt(String time) {
    return 'آخر مزامنة: $time';
  }

  @override
  String get syncError => 'فشلت المزامنة. تحقق من الإنترنت وحاول مجدداً.';

  @override
  String get syncErrorSetup =>
      'قاعدة البيانات السحابية تحتاج خطوة إعداد إضافية (الإذن مرفوض).';

  @override
  String get notSyncedYet => 'لم تتم المزامنة بعد';

  @override
  String get loginFailed => 'البريد أو كلمة المرور غير صحيحة.';

  @override
  String get confirmEmail => 'افتح الرابط في بريدك ثم سجّل الدخول.';

  @override
  String errorGeneric(String message) {
    return 'حدث خطأ: $message';
  }

  @override
  String loggedInAs(String email) {
    return 'مسجّل باسم $email';
  }

  @override
  String get logOutNote =>
      'بياناتك تبقى على هذا الهاتف. تتوقف المزامنة حتى تسجّل الدخول مجدداً.';

  @override
  String get catSavings => 'توفير / جمعية';

  @override
  String get catLoanPayment => 'دفعة قرض';

  @override
  String get catSavingsPayout => 'قبض الجمعية';

  @override
  String get catLoanReceived => 'قرض مستلم';

  @override
  String get addCategory => 'إضافة فئة';

  @override
  String get editCategory => 'تعديل الفئة';

  @override
  String get categoryName => 'الاسم';

  @override
  String get icon => 'الأيقونة';

  @override
  String get color => 'اللون';

  @override
  String get hide => 'إخفاء';

  @override
  String get show => 'إظهار';

  @override
  String get hiddenCategories => 'مخفية';

  @override
  String get hiddenCategoriesNote =>
      'الفئات المخفية لا تظهر عند إضافة عملية جديدة. العمليات القديمة تبقى كما هي.';

  @override
  String get nameRequired => 'أدخل اسماً';
}
