import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'l10n/languages.dart';
import 'l10n/translation_store.dart';

/// App-wide display preferences shared across the responsive shell and pages.
class AppSettings {
  AppSettings._();

  static final ValueNotifier<double> fontSize = ValueNotifier(16.0);
  static final ValueNotifier<bool> gridLayout = ValueNotifier(true);
  static final ValueNotifier<bool> darkMode = ValueNotifier(false);
  static final ValueNotifier<String> language = ValueNotifier(kDefaultLanguage);

  static const _kFontSize = 'dapur_font_size';
  static const _kGridLayout = 'dapur_grid_layout';
  static const _kDarkMode = 'dapur_dark_mode';
  static const _kLanguage = 'dapur_language';

  /// Switches language once its translations are loaded, so the screen never
  /// flashes English first.
  static Future<void> setLanguage(String code) async {
    _requestedLanguage = code;
    await TranslationStore.load([code]);
    // A newer tap may have arrived while this one was loading: last tap wins.
    if (_requestedLanguage == code) language.value = code;
  }

  static String _requestedLanguage = kDefaultLanguage;

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      fontSize.value = (prefs.getDouble(_kFontSize) ?? 16.0).clamp(13.0, 22.0);
      gridLayout.value = prefs.getBool(_kGridLayout) ?? true;
      darkMode.value = prefs.getBool(_kDarkMode) ?? false;
      final savedLanguage = prefs.getString(_kLanguage);
      language.value = isSupportedLanguage(savedLanguage)
          ? savedLanguage!
          : kDefaultLanguage;

      fontSize.addListener(() => prefs.setDouble(_kFontSize, fontSize.value));
      gridLayout
          .addListener(() => prefs.setBool(_kGridLayout, gridLayout.value));
      darkMode.addListener(() => prefs.setBool(_kDarkMode, darkMode.value));
      language.addListener(() => prefs.setString(_kLanguage, language.value));
    } catch (_) {
      // Keep defaults if browser storage is restricted.
    }
  }
}
