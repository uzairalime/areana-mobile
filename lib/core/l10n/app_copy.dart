import '../services/locator.dart';
import 'locale_cubit.dart';

/// Visible chrome copy. English stays the source string; Urdu is used
/// when the player picks اردو on the Language screen.
class AppCopy {
  const AppCopy._();

  static bool get isUrdu {
    if (!getIt.isRegistered<LocaleCubit>()) return false;
    return getIt<LocaleCubit>().state.languageCode == 'ur';
  }

  static String t(String english, String urdu) => isUrdu ? urdu : english;

  static String get language => t('Language', 'زبان');
  static String get english => 'English';
  static String get urdu => 'اردو';
  static String get settings => t('Settings', 'ترتیبات');
  static String get notifications => t('Notifications', 'اطلاعات');
  static String get helpSupport => t('Help and support', 'مدد اور سپورٹ');
  static String get legal => t('Legal and information', 'قانونی معلومات');
  static String get aboutApp => t('About app', 'ایپ کے بارے میں');
  static String get logout => t('Log out', 'لاگ آؤٹ');
  static String get deleteAccount => t('Delete account', 'اکاؤنٹ حذف کریں');
  static String get reportArena => t('Report this arena', 'اس arena کی رپورٹ کریں');
  static String get supportArena => t('Support for this arena', 'اس arena کے لیے سپورٹ');
  static String get alreadyReported => t('Already reported', 'رپورٹ پہلے ہو چکی ہے');
  static String get reportSent => t(
    'Report sent. Sportivo and the arena owner can review it.',
    'رپورٹ بھیج دی گئی۔ سپورٹیوو اور arena مالک اس کا جائزہ لے سکتے ہیں۔',
  );
  static String get languageHint => t(
    'Choose the language for menus and account screens.',
    'مینو اور اکاؤنٹ اسکرینز کی زبان منتخب کریں۔',
  );
}
