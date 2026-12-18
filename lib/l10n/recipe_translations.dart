import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../models/recipe.dart';
import 'app_strings.dart';
import 'translation_store.dart';

/// A recipe as shown in one language. Anything without a usable translation
/// (missing, or written for an older version of the recipe) falls back to the
/// live English text.
class LocalizedRecipe {
  final Recipe _recipe;
  final RecipeText? _text;
  final RecipeText? _source;

  LocalizedRecipe(String code, this._recipe)
      : _text = TranslationStore.recipe(code, _recipe.id),
        _source = TranslationStore.source(_recipe.id);

  late final String _name = _usableName ?? _recipe.name;

  late final RecipeText? _content = _usableContent;

  String get name => _name;

  String step(int index) => _content?.steps[index] ?? _recipe.steps[index];

  String ingredientName(int index) =>
      _content?.ingredients[index].name ?? _recipe.ingredients[index].name;

  /// The quantity for [servings], scaled from the translated text.
  String ingredientQuantity(int index, int servings) =>
      Ingredient.scaleQuantity(
        _content?.ingredients[index].quantity ??
            _recipe.ingredients[index].quantity,
        servings,
      );

  /// Extra text for search, so people can look up dishes in their language.
  String get searchText => [
        name,
        for (var i = 0; i < _recipe.ingredients.length; i++) ingredientName(i),
      ].join(' ');

  String? get _usableName => _source?.name == _recipe.name ? _text?.name : null;

  RecipeText? get _usableContent {
    final text = _text;
    final source = _source;
    if (text == null || source == null) return null;
    final sameSteps = listEquals(source.steps, _recipe.steps);
    final sameIngredients =
        source.ingredients.length == _recipe.ingredients.length &&
            [
              for (var i = 0; i < source.ingredients.length; i++)
                source.ingredients[i].name == _recipe.ingredients[i].name &&
                    source.ingredients[i].quantity ==
                        _recipe.ingredients[i].quantity,
            ].every((same) => same);
    final sameShape = text.steps.length == _recipe.steps.length &&
        text.ingredients.length == _recipe.ingredients.length;
    return sameSteps && sameIngredients && sameShape ? text : null;
  }
}

extension RecipeTranslate on BuildContext {
  LocalizedRecipe localized(Recipe recipe) =>
      LocalizedRecipe(AppLangScope.of(this), recipe);

  /// The dish name in the current language.
  String recipeName(Recipe recipe) => localized(recipe).name;
}

/// Short labels shared by the recipe cards.
extension RecipeLabels on BuildContext {
  /// "Malay · Dinner", skipping whatever is empty.
  String cuisineAndCategory(Recipe recipe) => [
        if (recipe.cuisine.isNotEmpty) trv(recipe.cuisine),
        if (recipe.category.isNotEmpty) trv(recipe.category),
      ].join(' · ');

  /// "480 kcal · Easy" (the difficulty is skipped when empty).
  String caloriesAndDifficulty(Recipe recipe) => [
        tr('kcal', {'n': recipe.calories}),
        if (recipe.difficulty.isNotEmpty) trv(recipe.difficulty),
      ].join(' · ');
}
