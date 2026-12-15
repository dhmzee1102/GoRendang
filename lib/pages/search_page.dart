import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../app_settings.dart';
import '../models/recipe.dart';
import '../theme/dapur_theme.dart';
import '../widgets/editorial_recipe_card.dart';
import 'recipe_detail_page.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  bool showFilters = false;
  String query = '';
  final _searchController = TextEditingController();

  final Set<String> selectedCuisines = {};
  final Set<String> selectedTypes = {};
  String? selectedDuration;
  final Set<String> selectedDifficulties = {};
  final Set<String> selectedIngredients = {};

  final cuisines = const ['Malay', 'Chinese', 'Indian', 'Western'];
  final types = const ['Breakfast', 'Lunch', 'Dinner', 'Snack', 'Side Dish'];
  final durations = const ['< 15 min', '15 - 30 min', '> 30 min'];
  final difficulties = const ['Easy', 'Medium', 'Hard'];
  final ingredients = const [
    'Chicken',
    'Rice',
    'Bread',
    'Egg',
    'Noodle',
    'Sardine',
  ];

  late Stream<List<Map<String, dynamic>>> _stream = _createStream();

  Stream<List<Map<String, dynamic>>> _createStream() {
    return Supabase.instance.client.from('recipes').stream(primaryKey: ['id']);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int get _activeFilters =>
      selectedCuisines.length +
      selectedTypes.length +
      (selectedDuration == null ? 0 : 1) +
      selectedDifficulties.length +
      selectedIngredients.length;

  bool _matches(Recipe r) {
    if (query.isNotEmpty) {
      final hay =
          '${r.name} ${r.cuisine} ${r.category} ${r.ingredients.map((i) => i.name).join(' ')}'
              .toLowerCase();
      if (!hay.contains(query)) return false;
    }
    if (selectedCuisines.isNotEmpty && !selectedCuisines.contains(r.cuisine)) {
      return false;
    }
    if (selectedTypes.isNotEmpty && !selectedTypes.contains(r.category)) {
      return false;
    }
    if (selectedDifficulties.isNotEmpty &&
        !selectedDifficulties.contains(r.difficulty)) {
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
            (key == 'noodle' &&
                (names.contains('mee') ||
                    names.contains('maggi') ||
                    names.contains('noodles'))) ||
            (key == 'egg' && names.contains('telur')) ||
            (key == 'chicken' && names.contains('ayam')) ||
            (key == 'rice' && names.contains('nasi')) ||
            (key == 'bread' && names.contains('roti')) ||
            (key == 'sardine' && names.contains('sardin'));
      });
      if (!hit) return false;
    }
    return true;
  }

  void _resetAll() {
    setState(() {
      _searchController.clear();
      query = '';
      selectedCuisines.clear();
      selectedTypes.clear();
      selectedDuration = null;
      selectedDifficulties.clear();
      selectedIngredients.clear();
    });
  }

  void _openRecipe(Recipe recipe) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RecipeDetailPage(recipeId: recipe.id)),
    );
  }

  Future<void> _toggleSave(Recipe recipe) async {
    await Supabase.instance.client
        .from('recipes')
        .update({'is_favorite': !recipe.isFavorite}).eq('id', recipe.id);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final pad = width >= DapurBreakpoints.desktop
        ? 36.0
        : (width >= DapurBreakpoints.tablet ? 24.0 : 16.0);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                pad,
                width >= DapurBreakpoints.tablet ? 28 : 16,
                pad,
                12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recipe Catalog',
                    style: DapurTheme.display(
                      context,
                      size: width >= DapurBreakpoints.tablet ? 30 : 24,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: (v) =>
                              setState(() => query = v.trim().toLowerCase()),
                          decoration: InputDecoration(
                            labelText: 'Search by dish or ingredient',
                            hintText: 'Try Rendang, Telur, Sardin, Pasta...',
                            prefixIcon: Icon(Icons.search_rounded,
                                color: context.mutedInk),
                            suffixIcon: query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Clear search text',
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => query = '');
                                    },
                                    icon: Icon(Icons.close,
                                        size: 18, color: context.mutedInk),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Badge(
                        isLabelVisible: _activeFilters > 0,
                        backgroundColor: DapurColors.terracotta,
                        label: Text('$_activeFilters'),
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: showFilters
                                ? DapurColors.terracotta
                                : context.cardBg,
                            foregroundColor:
                                showFilters ? Colors.white : context.ink,
                            minimumSize: const Size(48, 50),
                          ),
                          onPressed: () =>
                              setState(() => showFilters = !showFilters),
                          icon: const Icon(Icons.filter_list_rounded, size: 19),
                          label: Text(width >= 480 ? 'Filters' : 'Filter'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _stream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Could not load catalog',
                              style: DapurTheme.display(context, size: 20),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Check your connection and reload.',
                              style: TextStyle(color: context.mutedInk),
                            ),
                            const SizedBox(height: 14),
                            FilledButton(
                              onPressed: () =>
                                  setState(() => _stream = _createStream()),
                              child: const Text('Reload catalog'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(
                              color: DapurColors.terracotta),
                          const SizedBox(height: 12),
                          Text('Loading recipe catalog...',
                              style: TextStyle(color: context.mutedInk)),
                        ],
                      ),
                    );
                  }

                  final results = snapshot.data!
                      .map(Recipe.fromMap)
                      .where(_matches)
                      .toList();

                  return ValueListenableBuilder<bool>(
                    valueListenable: AppSettings.gridLayout,
                    builder: (context, isGrid, _) {
                      return CustomScrollView(
                        slivers: [
                          if (showFilters)
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(pad, 0, pad, 14),
                              sliver: SliverToBoxAdapter(
                                child: _buildFilterPanel(results.length),
                              ),
                            ),
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(pad, 0, pad, 10),
                            sliver: SliverToBoxAdapter(
                              child: Row(
                                children: [
                                  Text(
                                    '${results.length} matching recipe${results.length == 1 ? '' : 's'}',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: context.mutedInk,
                                    ),
                                  ),
                                  if (_activeFilters > 0 || query.isNotEmpty) ...[
                                    const SizedBox(width: 10),
                                    TextButton(
                                      onPressed: _resetAll,
                                      child: const Text('Clear all filters'),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          if (results.isEmpty)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(32),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.search_off_rounded,
                                          size: 40, color: context.accentInk),
                                      const SizedBox(height: 12),
                                      Text(
                                        'No recipes match your current filters',
                                        textAlign: TextAlign.center,
                                        style: DapurTheme.display(context,
                                            size: 20),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Try removing a filter or searching by a base ingredient like Ayam or Telur.',
                                        textAlign: TextAlign.center,
                                        style:
                                            TextStyle(color: context.mutedInk),
                                      ),
                                      const SizedBox(height: 16),
                                      FilledButton(
                                        onPressed: _resetAll,
                                        child: const Text('Reset search & filters'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          else
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(pad, 0, pad, 32),
                              sliver: SliverLayoutBuilder(
                                builder: (context, constraints) {
                                  if (!isGrid) {
                                    final cols =
                                        constraints.crossAxisExtent >= 760
                                            ? 2
                                            : 1;
                                    return SliverGrid(
                                      gridDelegate:
                                          SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: cols,
                                        mainAxisSpacing: 12,
                                        crossAxisSpacing: 12,
                                        mainAxisExtent: 112,
                                      ),
                                      delegate: SliverChildBuilderDelegate(
                                        (context, i) => EditorialRecipeCard(
                                          recipe: results[i],
                                          compact: true,
                                          onTap: () => _openRecipe(results[i]),
                                          onToggleSave: () =>
                                              _toggleSave(results[i]),
                                        ),
                                        childCount: results.length,
                                      ),
                                    );
                                  }

                                  final cols =
                                      constraints.crossAxisExtent >= 880
                                          ? 3
                                          : (constraints.crossAxisExtent >= 540
                                              ? 2
                                              : 1);
                                  return SliverGrid(
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: cols,
                                      mainAxisSpacing: 16,
                                      crossAxisSpacing: 16,
                                      childAspectRatio: cols == 1 ? 1.12 : 0.96,
                                    ),
                                    delegate: SliverChildBuilderDelegate(
                                      (context, i) => EditorialRecipeCard(
                                        recipe: results[i],
                                        onTap: () => _openRecipe(results[i]),
                                        onToggleSave: () =>
                                            _toggleSave(results[i]),
                                      ),
                                      childCount: results.length,
                                    ),
                                  );
                                },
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

  Widget _buildFilterPanel(int count) {
    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 8),
          child: Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
              color: context.ink,
            ),
          ),
        );

    Widget chipGroup(
      List<String> options,
      bool Function(String) isSelected,
      void Function(String) onToggle,
    ) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: options.map((opt) {
          final on = isSelected(opt);
          return FilterChip(
            label: Text(opt),
            selected: on,
            mouseCursor: SystemMouseCursors.click,
            onSelected: (_) => setState(() => onToggle(opt)),
            selectedColor: DapurColors.terracotta,
            checkmarkColor: Colors.white,
            backgroundColor: context.subtleBg,
            side: BorderSide(
              color: on ? DapurColors.terracotta : context.hairline,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DapurRadii.control),
            ),
            labelStyle: TextStyle(
              color: on ? Colors.white : context.ink,
              fontWeight: on ? FontWeight.w700 : FontWeight.w500,
              fontSize: 13,
            ),
          );
        }).toList(),
      );
    }

    void flip(Set<String> set, String value) =>
        set.contains(value) ? set.remove(value) : set.add(value);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(DapurRadii.card),
        border: Border.all(color: context.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Refine Recipes',
                  style: DapurTheme.display(context, size: 19),
                ),
              ),
              IconButton(
                tooltip: 'Collapse filter panel',
                onPressed: () => setState(() => showFilters = false),
                icon: Icon(Icons.keyboard_arrow_up_rounded, color: context.ink),
              ),
            ],
          ),
          label('Cuisine'),
          chipGroup(cuisines, selectedCuisines.contains,
              (v) => flip(selectedCuisines, v)),
          label('Meal time'),
          chipGroup(
              types, selectedTypes.contains, (v) => flip(selectedTypes, v)),
          label('Prep & cook duration'),
          chipGroup(durations, (v) => selectedDuration == v,
              (v) => selectedDuration = selectedDuration == v ? null : v),
          label('Difficulty'),
          chipGroup(difficulties, selectedDifficulties.contains,
              (v) => flip(selectedDifficulties, v)),
          label('Base ingredient (English & Malay)'),
          chipGroup(ingredients, selectedIngredients.contains,
              (v) => flip(selectedIngredients, v)),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton(
                onPressed: _activeFilters == 0 ? null : _resetAll,
                child: const Text('Reset filters'),
              ),
              FilledButton(
                onPressed: () => setState(() => showFilters = false),
                child: Text(
                  'Show $count recipe${count == 1 ? '' : 's'}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
