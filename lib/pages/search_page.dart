import 'package:flutter/material.dart';
import '../app_settings.dart';
import '../l10n/app_strings.dart';
import '../l10n/recipe_translations.dart';
import '../models/recipe.dart';
import '../recipe_store.dart';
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

  final _store = RecipeStore.instance;

  @override
  void initState() {
    super.initState();
    _store.ensureStarted();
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

  bool _matches(Recipe r, String lang) {
    if (query.isNotEmpty) {
      final hay =
          '${r.name} ${r.cuisine} ${r.category} ${r.ingredients.map((i) => i.name).join(' ')}'
              .toLowerCase();
      // Translated text is only built when the English text does not match.
      if (!hay.contains(query) &&
          !LocalizedRecipe(lang, r).searchText.toLowerCase().contains(query)) {
        return false;
      }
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
                    context.tr('navRecipeCatalog'),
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
                            labelText: context.tr('searchLabel'),
                            hintText: context.tr('searchHint'),
                            prefixIcon: Icon(Icons.search_rounded,
                                color: context.mutedInk),
                            suffixIcon: query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: context.tr('clearSearch'),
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
                          label: Text(context.tr(width >= 480 ? 'filtersBtn' : 'filterBtn')),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: _store,
                builder: (context, _) {
                  if (_store.error != null && _store.recipes.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              context.tr('couldNotLoadCatalog'),
                              style: DapurTheme.display(context, size: 20),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              context.tr('checkConn'),
                              style: TextStyle(color: context.mutedInk),
                            ),
                            const SizedBox(height: 14),
                            FilledButton(
                              onPressed: _store.reload,
                              child: Text(context.tr('reloadCatalog')),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  if (_store.isLoading && _store.recipes.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(
                              color: DapurColors.terracotta),
                          const SizedBox(height: 12),
                          Text(context.tr('loadingCatalog'),
                              style: TextStyle(color: context.mutedInk)),
                        ],
                      ),
                    );
                  }

                  final lang = AppLangScope.of(context);
                  final results =
                      _store.recipes.where((r) => _matches(r, lang)).toList();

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
                                    context.trn('matching', results.length),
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
                                      child: Text(context.tr('clearAllFilters')),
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
                                        context.tr('noMatchTitle'),
                                        textAlign: TextAlign.center,
                                        style: DapurTheme.display(context,
                                            size: 20),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        context.tr('noMatchDetail'),
                                        textAlign: TextAlign.center,
                                        style:
                                            TextStyle(color: context.mutedInk),
                                      ),
                                      const SizedBox(height: 16),
                                      FilledButton(
                                        onPressed: _resetAll,
                                        child: Text(context.tr('resetSearch')),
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
                                              _store.toggleSaved(results[i]),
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
                                            _store.toggleSaved(results[i]),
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
            label: Text(context.trv(opt)),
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
                  context.tr('refine'),
                  style: DapurTheme.display(context, size: 19),
                ),
              ),
              IconButton(
                tooltip: context.tr('collapseFilters'),
                onPressed: () => setState(() => showFilters = false),
                icon: Icon(Icons.keyboard_arrow_up_rounded, color: context.ink),
              ),
            ],
          ),
          label(context.tr('fCuisine')),
          chipGroup(cuisines, selectedCuisines.contains,
              (v) => flip(selectedCuisines, v)),
          label(context.tr('fMeal')),
          chipGroup(
              types, selectedTypes.contains, (v) => flip(selectedTypes, v)),
          label(context.tr('fDuration')),
          chipGroup(durations, (v) => selectedDuration == v,
              (v) => selectedDuration = selectedDuration == v ? null : v),
          label(context.tr('fDifficulty')),
          chipGroup(difficulties, selectedDifficulties.contains,
              (v) => flip(selectedDifficulties, v)),
          label(context.tr('fIngredient')),
          chipGroup(ingredients, selectedIngredients.contains,
              (v) => flip(selectedIngredients, v)),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton(
                onPressed: _activeFilters == 0 ? null : _resetAll,
                child: Text(context.tr('resetFilters')),
              ),
              FilledButton(
                onPressed: () => setState(() => showFilters = false),
                child: Text(
                  context.trn('showN', count),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
