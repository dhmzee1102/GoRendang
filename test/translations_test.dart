import 'dart:convert';
import 'dart:io';

import 'package:flutter_app/l10n/languages.dart';
import 'package:flutter_app/l10n/recipe_translations.dart';
import 'package:flutter_app/l10n/translation_store.dart';
import 'package:flutter_app/models/recipe.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json(String file) =>
    json.decode(File('assets/translations/$file.json').readAsStringSync())
        as Map<String, dynamic>;

/// A live recipe identical to the English source of recipe [id].
Recipe _liveRecipe(String id, {String? name, List<String>? steps}) {
  final source = _json('source')[id] as Map<String, dynamic>;
  return Recipe(
    id: id,
    name: name ?? source['name'] as String,
    calories: 1,
    duration: 1,
    rating: 1,
    reviews: 1,
    imageUrl: '',
    steps: steps ?? List<String>.from(source['steps'] as List),
    ingredients: [
      for (final i in source['ingredients'] as List)
        Ingredient(name: i['name'], quantity: i['quantity'], icon: ''),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final codes = kSupportedLanguages.map((l) => l.code).toList();

  test('every language has the same UI keys as English', () {
    Set<String> keys(String code) =>
        _json('ui_$code').keys.where((k) => !k.endsWith('.one')).toSet();
    for (final code in codes) {
      expect(keys(kDefaultLanguage).difference(keys(code)), isEmpty,
          reason: '$code is missing keys');
      expect(keys(code).difference(keys(kDefaultLanguage)), isEmpty,
          reason: '$code has extra keys');
    }
  });

  test('every tr()/trn() key used in lib/ exists in the English strings', () {
    final english = _json('ui_$kDefaultLanguage').keys.toSet();
    final call = RegExp(r'\.trn?\(');
    final quoted = RegExp(r"'([A-Za-z0-9_.]+)'");
    final unknown = <String>[];
    for (final file in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final source = file.readAsStringSync();
      for (final m in call.allMatches(source)) {
        // The first argument is everything up to the first comma or the
        // closing parenthesis, so ternaries like tr(a ? 'x' : 'y') count both.
        var end = m.end;
        while (end < source.length && !',)'.contains(source[end])) {
          end++;
        }
        for (final q in quoted.allMatches(source.substring(m.end, end))) {
          final key = q.group(1)!;
          if (!english.contains(key)) unknown.add('${file.path}: $key');
        }
      }
    }
    expect(unknown, isEmpty);
  });

  test('every language translates exactly the recipes in source.json', () {
    final ids = _json('source').keys.toSet();
    for (final code in codes) {
      expect(_json(code).keys.toSet(), ids, reason: '$code recipe ids differ');
    }
  });

  test('translations have as many steps and ingredients as the source', () {
    final source = _json('source');
    for (final code in codes.where((c) => c != kDefaultLanguage)) {
      final data = _json(code);
      for (final id in source.keys) {
        final s = source[id] as Map<String, dynamic>;
        final t = data[id] as Map<String, dynamic>;
        expect((t['steps'] as List).length, (s['steps'] as List).length,
            reason: '$code steps differ for $id');
        expect((t['ingredients'] as List).length,
            (s['ingredients'] as List).length,
            reason: '$code ingredients differ for $id');
      }
    }
  });

  group('LocalizedRecipe', () {
    final id = _json('source').keys.first;

    setUpAll(() => TranslationStore.load(['ms']));

    test('uses the translation while the recipe matches its source', () {
      final ms = _json('ms')[id] as Map<String, dynamic>;
      final localized = LocalizedRecipe('ms', _liveRecipe(id));
      expect(localized.name, ms['name']);
      expect(localized.step(0), (ms['steps'] as List).first);
      expect(localized.ingredientName(0),
          ((ms['ingredients'] as List).first as Map)['name']);
    });

    test('falls back to English once the recipe is edited', () {
      final source = _json('source')[id] as Map<String, dynamic>;
      final steps = List<String>.from(source['steps'] as List)..[0] = 'Edited.';
      final edited = LocalizedRecipe('ms', _liveRecipe(id, steps: steps));
      expect(edited.step(0), 'Edited.');
      expect(edited.ingredientName(0),
          (source['ingredients'] as List).first['name']);

      final renamed = LocalizedRecipe('ms', _liveRecipe(id, name: 'Renamed'));
      expect(renamed.name, 'Renamed');
    });
  });
}
