import 'package:flutter/widgets.dart';

import 'languages.dart';
import 'translation_store.dart';

/// Makes the selected language available to the widget tree. Widgets that call
/// `context.tr(...)` rebuild automatically when the language changes.
class AppLangScope extends InheritedWidget {
  final String code;

  const AppLangScope({super.key, required this.code, required super.child});

  static String of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppLangScope>();
    return scope?.code ?? kDefaultLanguage;
  }

  @override
  bool updateShouldNotify(AppLangScope oldWidget) => oldWidget.code != code;
}

extension AppTranslate on BuildContext {
  /// Translates [key]. Placeholders like `{name}` are filled from [args].
  /// Falls back to English, then to the key itself, if a string is missing.
  String tr(String key, [Map<String, Object> args = const {}]) {
    return _fill(_lookup(AppLangScope.of(this), key), args);
  }

  /// Like [tr] but picks the singular form (`key.one`) when [n] is 1 and the
  /// language defines one. `{n}` is filled in automatically.
  String trn(String key, int n, [Map<String, Object> args = const {}]) {
    final code = AppLangScope.of(this);
    String? one;
    if (n == 1) {
      one = TranslationStore.ui(code, '$key.one');
    }
    final template = one ?? _lookup(code, key);
    return _fill(template, {...args, 'n': n});
  }

  /// Translates a value that comes from the recipe data or a filter (for
  /// example a cuisine, meal time or difficulty). Unknown values are shown as
  /// they are.
  String trv(String value) {
    return _lookupOrNull(AppLangScope.of(this), 'v.$value') ?? value;
  }
}

String? _lookupOrNull(String code, String key) =>
    TranslationStore.ui(code, key) ??
    TranslationStore.ui(kDefaultLanguage, key);

String _lookup(String code, String key) => _lookupOrNull(code, key) ?? key;

String _fill(String template, Map<String, Object> args) {
  var out = template;
  args.forEach((name, value) {
    out = out.replaceAll('{$name}', '$value');
  });
  return out;
}
