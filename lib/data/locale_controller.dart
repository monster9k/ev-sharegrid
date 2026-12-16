import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleController extends ValueNotifier<Locale> {
  LocaleController([Locale initial = defaultLocale])
    : super(_normalize(initial));

  static const storageKey = 'app_locale';
  static const defaultLocale = Locale('vi');
  static const supportedLocales = [Locale('vi'), Locale('en')];

  static Locale _normalize(Locale? locale) =>
      locale?.languageCode.toLowerCase() == 'en'
      ? const Locale('en')
      : defaultLocale;

  static Locale fromCode(String? code) =>
      code?.trim().toLowerCase() == 'en' ? const Locale('en') : defaultLocale;

  bool get isEnglish => value.languageCode == 'en';

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(storageKey);
      value = fromCode(saved);
    } catch (_) {
      value = defaultLocale;
    }
  }

  Future<void> setLocale(Locale next) async {
    final normalized = _normalize(next);
    if (value != normalized) {
      value = normalized;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(storageKey, normalized.languageCode);
    } catch (_) {}
  }

  void setLocaleSync(Locale next) {
    final normalized = _normalize(next);
    if (value != normalized) {
      value = normalized;
    }
  }
}

final appLocaleController = LocaleController();

class LocaleScope extends InheritedNotifier<LocaleController> {
  const LocaleScope({
    super.key,
    required LocaleController controller,
    required super.child,
  }) : super(notifier: controller);

  static LocaleController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LocaleScope>()?.notifier ??
      appLocaleController;
}
