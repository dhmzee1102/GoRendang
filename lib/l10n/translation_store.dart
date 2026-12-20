import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// One ingredient line (name and quantity text).
class IngredientText {
  final String name;
  final String quantity;
  const IngredientText(this.name, this.quantity);
}

/// The text of one recipe: name, preparation steps and ingredients. Used both
/// for the English source and for each translation.
class RecipeText {
  final String? name;
  final List<String> steps;
  final List<IngredientText> ingredients;

  const RecipeText(
      {this.name, this.steps = const [], this.ingredients = const []});

  factory RecipeText.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    final steps = json['steps'];
    final ingredients = json['ingredients'];
    return RecipeText(
      name: name is String && name.trim().isNotEmpty ? name : null,
      steps: steps is List ? [for (final s in steps) '$s'] : const [],
      ingredients: ingredients is List
          ? [
              for (final i in ingredients)
                if (i is Map)
                  IngredientText(
                      '${i['name'] ?? ''}', '${i['quantity'] ?? ''}'),
            ]
          : const [],
    );
  }
}

/// Everything loaded from `assets/translations/`:
///
/// * `source.json`: the English recipes the translations were written for.
///   A translation is only used while the live recipe still equals its source,
///   so editing a recipe never shows the translation of something else.
/// * `<code>.json`: translated recipe text, keyed by recipe id.
/// * `ui_<code>.json`: interface strings.
///
/// Only the languages asked for are loaded. A missing or broken file means that
/// language falls back to English.
class TranslationStore {
  TranslationStore._();

  static final Map<String, Map<String, String>> _ui = {};
  static final Map<String, Map<String, RecipeText>> _recipes = {};
  static final Map<String, RecipeText> _source = {};
  static final Map<String, Future<void>> _loading = {};

  /// Loads the English source and each of [codes], once. Safe to call again.
  static Future<void> load(Iterable<String> codes) => Future.wait([
        _once('source', _loadSource),
        for (final code in codes) _once(code, () => _loadLanguage(code)),
      ]);

  static Future<void> _once(String key, Future<void> Function() load) =>
      _loading.putIfAbsent(key, load);

  static Future<void> _loadSource() async {
    final data = await _readJson('source');
    if (data != null) _source.addAll(_parseRecipes(data));
  }

  static Future<void> _loadLanguage(String code) async {
    final results = await Future.wait([_readJson('ui_$code'), _readJson(code)]);
    final ui = results[0];
    final recipes = results[1];
    if (ui != null) {
      _ui[code] = {for (final e in ui.entries) e.key: '${e.value}'};
    }
    if (recipes != null) _recipes[code] = _parseRecipes(recipes);
  }

  static Map<String, RecipeText> _parseRecipes(Map<String, dynamic> data) => {
        for (final e in data.entries)
          if (e.value is Map<String, dynamic>)
            e.key: RecipeText.fromJson(e.value as Map<String, dynamic>),
      };

  static Future<Map<String, dynamic>?> _readJson(String file) async {
    try {
      final raw = await rootBundle.loadString('assets/translations/$file.json');
      return json.decode(raw) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Translations "$file" not loaded: $e');
      return null;
    }
  }

  static String? ui(String code, String key) => _ui[code]?[key];

  static RecipeText? recipe(String code, String id) => _recipes[code]?[id];

  /// The English text a recipe's translations were written for.
  static RecipeText? source(String id) => _source[id];
}
