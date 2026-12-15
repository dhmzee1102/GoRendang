import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide display preferences shared across the responsive shell and pages.
class AppSettings {
  AppSettings._();

  static final ValueNotifier<double> fontSize = ValueNotifier(16.0);
  static final ValueNotifier<bool> gridLayout = ValueNotifier(true);
  static final ValueNotifier<bool> darkMode = ValueNotifier(false);

  static const _kFontSize = 'dapur_font_size';
  static const _kGridLayout = 'dapur_grid_layout';
  static const _kDarkMode = 'dapur_dark_mode';

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      fontSize.value = (prefs.getDouble(_kFontSize) ?? 16.0).clamp(13.0, 22.0);
      gridLayout.value = prefs.getBool(_kGridLayout) ?? true;
      darkMode.value = prefs.getBool(_kDarkMode) ?? false;

      fontSize.addListener(() => prefs.setDouble(_kFontSize, fontSize.value));
      gridLayout.addListener(() => prefs.setBool(_kGridLayout, gridLayout.value));
      darkMode.addListener(() => prefs.setBool(_kDarkMode, darkMode.value));
    } catch (_) {
      // Keep defaults if browser storage is restricted.
    }
  }
}
