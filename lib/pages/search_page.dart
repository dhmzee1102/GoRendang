import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../app_settings.dart';
import '../models/recipe.dart';
import '../widgets/recipe_image.dart';
import 'recipe_detail_page.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({Key? key}) : super(key: key);

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  bool showFilters = false;
  String query = '';

  final Set<String> selectedCuisines = {};
  final Set<String> selectedTypes = {};
  String? selectedDuration;
  final Set<String> selectedDifficulties = {};
  final Set<String> selectedIngredients = {};

  final cuisines = const ['Malay', 'Chinese', 'Indian', 'Western'];
  final types = const ['Breakfast', 'Lunch', 'Dinner', 'Snack', 'Side Dish'];
  final durations = const ['< 15 min', '15 - 30 min', '> 30 min'];
  final difficulties = const ['Easy', 'Medium', 'Hard'];
  final ingredients = const ['Chicken', 'Rice', 'Bread', 'Egg', 'Noodle', 'Sardine'];

  final _stream = Supabase.instance.client
      .from('recipes')
      .stream(primaryKey: ['id']);

  int get _activeFilters =>
      selectedCuisines.length +
      selectedTypes.length +
      (selectedDuration == null ? 0 : 1) +
      selectedDifficulties.length +
      selectedIngredients.length;

  bool _matches(Recipe r) {
    if (query.isNotEmpty && !r.name.toLowerCase().contains(query)) return false;
    if (selectedCuisines.isNotEmpty && !selectedCuisines.contains(r.cuisine)) return false;
    if (selectedTypes.isNotEmpty && !selectedTypes.contains(r.category)) return false;
    if (selectedDifficulties.isNotEmpty && !selectedDifficulties.contains(r.difficulty)) {
      return false;
    }
    switch (selectedDuration) {
      case '< 15 min':
        if (r.duration >= 15) return false;
        break;
      case '15 - 30 min':
        if (r.duration < 15 || r.duration > 30) return false;
        break;
      case '> 30 min':
        if (r.duration <= 30) return false;
        break;
    }
    if (selectedIngredients.isNotEmpty) {
      final names = r.ingredients.map((i) => i.name.toLowerCase()).join(' ');
      final hit = selectedIngredients.every((ing) {
        final key = ing.toLowerCase();
        return names.contains(key) ||
            (key == 'noodle' && (names.contains('mee') || names.contains('noodles'))) ||
            (key == 'egg' && names.contains('telur')) ||
            (key == 'chicken' && names.contains('ayam')) ||
            (key == 'sardine' && names.contains('sardin'));
      });
      if (!hit) return false;
    }
    return true;
  }

  void _reset() => setState(() {
        selectedCuisines.clear();
        selectedTypes.clear();
        selectedDuration = null;
        selectedDifficulties.clear();
        selectedIngredients.clear();
      });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
                      decoration: InputDecoration(
                        hintText: 'Search: Nasi, Maggi...',
                        hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
                        prefixIcon: const Icon(Icons.search, color: Colors.grey),
                        filled: true,
                        fillColor: theme.cardColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Badge(
                    isLabelVisible: _activeFilters > 0,
                    label: Text('$_activeFilters'),
                    child: IconButton.filled(
                      tooltip: showFilters ? 'Hide filters' : 'Show filters',
                      style: IconButton.styleFrom(
                        backgroundColor:
                            showFilters ? const Color(brandColor) : theme.cardColor,
                        foregroundColor:
                            showFilters ? Colors.white : const Color(brandColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        minimumSize: const Size(50, 50),
                      ),
                      onPressed: () => setState(() => showFilters = !showFilters),
                      icon: const Icon(Icons.tune),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _stream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(child: Text('Could not load recipes.'));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final results = snapshot.data!
                      .map(Recipe.fromMap)
                      .where(_matches)
                      .toList();

                  return ValueListenableBuilder<bool>(
                    valueListenable: AppSettings.gridLayout,
                    builder: (context, grid, _) {
                      return CustomScrollView(
                        slivers: [
                          if (showFilters)
                            SliverToBoxAdapter(child: _buildFilters(results.length)),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                            sliver: SliverToBoxAdapter(
                              child: Text(
                                '${results.length} recipe${results.length == 1 ? '' : 's'}',
                                style: TextStyle(color: Colors.grey[700]),
                              ),
                            ),
                          ),
                          if (results.isEmpty)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text('No recipes match these filters.'),
                                    if (_activeFilters > 0)
                                      TextButton(
                                        onPressed: _reset,
                                        child: const Text('Clear filters'),
                                      ),
                                  ],
                                ),
                              ),
                            )
                          else
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                              sliver: SliverGrid(
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: grid ? 2 : 1,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: grid ? 0.9 : 2.2,
                                ),
                                delegate: SliverChildBuilderDelegate(
                                  (context, i) => SearchRecipeCard(recipe: results[i]),
                                  childCount: results.length,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters(int count) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    Widget title(String t) => Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 8),
          child: Text(t,
              style: TextStyle(fontWeight: FontWeight.bold, color: onSurface)),
        );

    Widget chips(List<String> options, bool Function(String) isOn, void Function(String) toggle) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: options.map((o) {
          final on = isOn(o);
          return FilterChip(
            label: Text(o),
            selected: on,
            onSelected: (_) => setState(() => toggle(o)),
            selectedColor: const Color(brandColor),
            checkmarkColor: Colors.white,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            side: BorderSide.none,
            labelStyle: TextStyle(color: on ? Colors.white : onSurface),
          );
        }).toList(),
      );
    }

    void flip(Set<String> s, String v) => s.contains(v) ? s.remove(v) : s.add(v);

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Filters',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          title('Cuisine'),
          chips(cuisines, selectedCuisines.contains, (v) => flip(selectedCuisines, v)),
          title('Meal type'),
          chips(types, selectedTypes.contains, (v) => flip(selectedTypes, v)),
          title('Duration'),
          chips(durations, (v) => selectedDuration == v,
              (v) => selectedDuration = selectedDuration == v ? null : v),
          title('Difficulty'),
          chips(difficulties, selectedDifficulties.contains,
              (v) => flip(selectedDifficulties, v)),
          title('Ingredients'),
          chips(ingredients, selectedIngredients.contains,
              (v) => flip(selectedIngredients, v)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _activeFilters == 0 ? null : _reset,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(brandColor),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () => setState(() => showFilters = false),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(brandColor),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text('Show $count'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SearchRecipeCard extends StatelessWidget {
  final Recipe recipe;

  const SearchRecipeCard({Key? key, required this.recipe}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      color: Colors.grey[300],
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => RecipeDetailPage(recipeId: recipe.id)),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            RecipeImage(recipe.imageUrl),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.35, 1.0],
                  colors: [Colors.transparent, Color(0xD9000000)],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${recipe.duration} min · ${recipe.difficulty}',
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
