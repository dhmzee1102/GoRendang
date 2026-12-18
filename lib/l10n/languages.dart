import 'package:flutter/widgets.dart';

/// A language the app can be shown in.
class AppLanguage {
  final String code;
  final String nativeName;
  const AppLanguage(this.code, this.nativeName);

  Locale get locale => Locale(code);
}

/// Languages offered in Settings. Names are always shown in their own script.
const List<AppLanguage> kSupportedLanguages = [
  AppLanguage('ms', 'Bahasa Melayu'),
  AppLanguage('en', 'English'),
  AppLanguage('zh', '中文'),
  AppLanguage('ta', 'தமிழ்'),
];

const String kDefaultLanguage = 'en';

bool isSupportedLanguage(String? code) =>
    kSupportedLanguages.any((l) => l.code == code);
