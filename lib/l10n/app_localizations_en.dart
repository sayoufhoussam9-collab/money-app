// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Money';

  @override
  String get navHome => 'Home';

  @override
  String get navTransactions => 'Transactions';

  @override
  String get navBudgets => 'Budgets';

  @override
  String get navReports => 'Reports';

  @override
  String get settings => 'Settings';

  @override
  String get balance => 'Total balance';

  @override
  String get income => 'Income';

  @override
  String get expense => 'Expense';

  @override
  String get spending => 'Spending';

  @override
  String get thisMonth => 'This month';

  @override
  String get recentTransactions => 'Recent transactions';

  @override
  String get noTransactions =>
      'No transactions yet. Tap + to add your first one.';

  @override
  String get addTransaction => 'Add';

  @override
  String get amount => 'Amount';

  @override
  String get category => 'Category';

  @override
  String get note => 'Note (optional)';

  @override
  String get save => 'Save';

  @override
  String get repeat => 'Repeat';

  @override
  String get repeatNever => 'Never';

  @override
  String get repeatWeekly => 'Weekly';

  @override
  String get repeatMonthly => 'Monthly';

  @override
  String get today => 'Today';

  @override
  String get budgetsEmpty =>
      'Set a monthly limit for a category to see it here.';

  @override
  String get reportsEmpty =>
      'Charts will appear after you add some transactions.';

  @override
  String get language => 'Language';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get categories => 'Categories';

  @override
  String get repeatingItems => 'Repeating items';

  @override
  String get exportCsv => 'Export to CSV';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get catFood => 'Food';

  @override
  String get catTransport => 'Transport';

  @override
  String get catBills => 'Bills';

  @override
  String get catRent => 'Rent';

  @override
  String get catShopping => 'Shopping';

  @override
  String get catHealth => 'Health';

  @override
  String get catFun => 'Fun';

  @override
  String get catEducation => 'Education';

  @override
  String get catOther => 'Other';

  @override
  String get catSalary => 'Salary';

  @override
  String get catGift => 'Gift';

  @override
  String get catExtra => 'Extra income';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get deleted => 'Deleted';

  @override
  String get undo => 'Undo';

  @override
  String get date => 'Date';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get search => 'Search notes or categories';

  @override
  String get allCategories => 'All categories';

  @override
  String get noResults => 'Nothing found for this month.';

  @override
  String get editTransaction => 'Edit transaction';

  @override
  String get deleteConfirm => 'Delete this transaction?';

  @override
  String get cancel => 'Cancel';

  @override
  String get saved => 'Saved';

  @override
  String get setLimit => 'Set monthly limit';

  @override
  String get removeLimit => 'Remove limit';

  @override
  String get noLimit => 'No limit';

  @override
  String spentOfLimit(String spent, String limit) {
    return '$spent of $limit';
  }

  @override
  String leftAmount(String amount) {
    return '$amount left';
  }

  @override
  String overAmount(String amount) {
    return '$amount over';
  }

  @override
  String get budgetWarnings => 'Budget warnings';

  @override
  String get budgetNearLimit => 'Close to the limit';

  @override
  String get budgetOverLimit => 'Over the limit';

  @override
  String get budgetsHint =>
      'Tap a category to set a monthly limit. You get a warning at 80%.';

  @override
  String get limitAmount => 'Monthly limit (\$)';

  @override
  String get repeatingEmpty =>
      'No repeating items. Choose Weekly or Monthly when you add a transaction.';

  @override
  String nextOn(String date) {
    return 'Next: $date';
  }

  @override
  String get stopRepeating => 'Stop repeating';

  @override
  String get stopRepeatingConfirm =>
      'Stop this repeating item? Past transactions stay.';

  @override
  String get everyWeek => 'Every week';

  @override
  String get everyMonth => 'Every month';

  @override
  String get spendingByCategory => 'Spending by category';

  @override
  String get lastSixMonths => 'Income and spending, last 6 months';

  @override
  String get exportEmpty => 'Nothing to export yet.';

  @override
  String get exportFailed => 'Could not export the file.';

  @override
  String get noSpendingThisMonth => 'No spending this month.';

  @override
  String get account => 'Account and sync';

  @override
  String get accountSubtitleOff =>
      'Log in to keep your data safe in the cloud and use it on other devices';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password (6 or more characters)';

  @override
  String get logIn => 'Log in';

  @override
  String get createAccount => 'Create account';

  @override
  String get haveAccount => 'I already have an account';

  @override
  String get noAccount => 'I\'m new, create an account';

  @override
  String get logOut => 'Log out';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncing => 'Syncing...';

  @override
  String syncedAt(String time) {
    return 'Last synced: $time';
  }

  @override
  String get syncError => 'Sync failed. Check your internet and try again.';

  @override
  String get syncErrorSetup =>
      'The cloud database needs one more setup step (permission denied).';

  @override
  String get notSyncedYet => 'Not synced yet';

  @override
  String get loginFailed => 'Wrong email or password.';

  @override
  String get confirmEmail => 'Check your email and open the link, then log in.';

  @override
  String errorGeneric(String message) {
    return 'Something went wrong: $message';
  }

  @override
  String loggedInAs(String email) {
    return 'Logged in as $email';
  }

  @override
  String get logOutNote =>
      'Your data stays on this phone. It stops syncing until you log in again.';

  @override
  String get catSavings => 'Savings (Jamiya)';

  @override
  String get catLoanPayment => 'Loan payment';

  @override
  String get catSavingsPayout => 'Jamiya payout';

  @override
  String get catLoanReceived => 'Loan received';

  @override
  String get addCategory => 'Add category';

  @override
  String get editCategory => 'Edit category';

  @override
  String get categoryName => 'Name';

  @override
  String get icon => 'Icon';

  @override
  String get color => 'Color';

  @override
  String get hide => 'Hide';

  @override
  String get show => 'Show';

  @override
  String get hiddenCategories => 'Hidden';

  @override
  String get hiddenCategoriesNote =>
      'Hidden categories are not offered for new items. Old items keep them.';

  @override
  String get nameRequired => 'Please enter a name';
}
