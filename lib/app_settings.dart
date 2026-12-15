import 'package:flutter/foundation.dart';

/// App-wide preferences shared between the Settings page and the rest of the UI.
class AppSettings {
  AppSettings._();

  static final ValueNotifier<double> fontSize = ValueNotifier(16.0);
  static final ValueNotifier<bool> gridLayout = ValueNotifier(true);
}

const brandColor = 0xFFB86428;
