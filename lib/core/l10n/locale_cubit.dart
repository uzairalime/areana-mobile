import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App language. English is the default. Urdu is stored as `ur`.
class LocaleCubit extends Cubit<Locale> {
  LocaleCubit() : super(const Locale('en'));

  static const _key = 'areana.locale';

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    emit(_localeOf(prefs.getString(_key)));
  }

  Future<void> setCode(String code) async {
    final locale = _localeOf(code);
    emit(locale);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, locale.languageCode);
  }

  Locale _localeOf(String? code) =>
      code == 'ur' ? const Locale('ur') : const Locale('en');
}
