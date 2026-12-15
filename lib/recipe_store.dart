import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models/recipe.dart';

/// Shared reactive recipe store with instant optimistic bookmark updates
/// backed by Supabase Postgres + Realtime.
class RecipeStore extends ChangeNotifier {
  RecipeStore._();

  static final RecipeStore instance = RecipeStore._();

  List<Recipe> _recipes = [];
  bool _loading = true;
  Object? _error;
  StreamSubscription<List<Map<String, dynamic>>>? _sub;

  List<Recipe> get recipes => _recipes;
  bool get isLoading => _loading;
  Object? get error => _error;

  void ensureStarted() {
    if (_sub != null) return;
    reload();
  }

  void reload() {
    _sub?.cancel();
    _loading = _recipes.isEmpty;
    _error = null;
    notifyListeners();

    _sub = Supabase.instance.client
        .from('recipes')
        .stream(primaryKey: ['id']).listen(
      (rows) {
        _recipes = rows.map(Recipe.fromMap).toList();
        _loading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object err) {
        _error = err;
        _loading = false;
        notifyListeners();
      },
    );
  }

  Recipe? byId(String id) {
    for (final r in _recipes) {
      if (r.id == id) return r;
    }
    return null;
  }

  Future<void> setSaved(String id, bool saved) async {
    final idx = _recipes.indexWhere((r) => r.id == id);
    bool? previous;
    if (idx != -1) {
      previous = _recipes[idx].isFavorite;
      _recipes[idx].isFavorite = saved;
      notifyListeners();
    }
    try {
      await Supabase.instance.client
          .from('recipes')
          .update({'is_favorite': saved}).eq('id', id);
    } catch (e) {
      if (idx != -1 && previous != null) {
        _recipes[idx].isFavorite = previous;
        notifyListeners();
      }
      rethrow;
    }
  }

  Future<void> toggleSaved(Recipe recipe) =>
      setSaved(recipe.id, !recipe.isFavorite);
}
