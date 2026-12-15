import 'dart:math';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/recipe.dart';
import '../theme/dapur_theme.dart';
import '../widgets/editorial_recipe_card.dart';
import '../widgets/recipe_image.dart';
import 'recipe_detail_page.dart';

class HomePage extends StatefulWidget {
  final VoidCallback? onOpenSearch;

  const HomePage({super.key, this.onOpenSearch});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String selectedCategory = 'All';
  late Stream<List<Map<String, dynamic>>> _stream = _createStream();

  final List<String> categories = const [
    'All',
    'Breakfast',
    'Lunch',
    'Dinner',
    'Snack',
    'Side Dish',
  ];

  Stream<List<Map<String, dynamic>>> _createStream() {
    return Supabase.instance.client.from('recipes').stream(primaryKey: ['id']);
  }

  void _retry() {
    setState(() => _stream = _createStream());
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
    final horizontalPad = width >= DapurBreakpoints.desktop
        ? 36.0
        : (width >= DapurBreakpoints.tablet ? 24.0 : 16.0);

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _StatusPane(
            icon: Icons.wifi_off_rounded,
            title: 'Could not reach the recipe notebook',
            detail: 'Check your internet connection and reload the recipes.',
            actionLabel: 'Reload recipes',
            onAction: _retry,
          );
        }

        if (!snapshot.hasData) {
          return const _LoadingPane(label: 'Loading Malaysian kitchen notebook...');
        }

        final all = snapshot.data!.map(Recipe.fromMap).toList();
        if (all.isEmpty) {
          return _StatusPane(
            icon: Icons.menu_book_outlined,
            title: 'No recipes in the notebook yet',
            detail: 'Add recipes to Supabase to populate your kitchen catalog.',
            actionLabel: 'Check again',
            onAction: _retry,
          );
        }

        // Pick a signature Malaysian dish (Chicken Rendang if present) as spotlight.
        final spotlight = all.firstWhere(
          (r) => r.name.toLowerCase().contains('rendang'),
          orElse: () => all.first,
        );

        final quickDishes = all
            .where((r) => r.duration > 0 && r.duration <= 20 && r.id != spotlight.id)
            .take(6)
            .toList();

        final filtered = selectedCategory == 'All'
            ? all
            : all.where((r) => r.category == selectedCategory).toList();

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPad,
                    width >= DapurBreakpoints.tablet ? 28 : 20,
                    horizontalPad,
                    8,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _EditorialIntroHeader(
                      totalRecipes: all.length,
                      onOpenCatalog: widget.onOpenSearch,
                      onPickRandom: () =>
                          _openRecipe(all[Random().nextInt(all.length)]),
                    ),
                  ),
                ),

                // Section 1: Asymmetric Editorial Dish Spotlight (RHYTHM 2)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                      horizontalPad, 16, horizontalPad, 28),
                  sliver: SliverToBoxAdapter(
                    child: _SpotlightHeroCard(
                      recipe: spotlight,
                      onRead: () => _openRecipe(spotlight),
                      onToggleSave: () => _toggleSave(spotlight),
                    ),
                  ),
                ),

                // Section 2: Weeknight Quick Dishes (20 min or under) in compact row cards
                if (quickDishes.isNotEmpty) ...[
                  SliverPadding(
                    padding:
                        EdgeInsets.fromLTRB(horizontalPad, 0, horizontalPad, 12),
                    sliver: SliverToBoxAdapter(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ready in 20 Minutes',
                                  style: DapurTheme.display(context, size: 22),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Fast weeknight dishes when the kuali is already hot.',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: context.mutedInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (widget.onOpenSearch != null)
                            TextButton(
                              onPressed: widget.onOpenSearch,
                              child: const Text('Filter by time'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                        horizontalPad, 0, horizontalPad, 32),
                    sliver: SliverLayoutBuilder(
                      builder: (context, constraints) {
                        final cols = constraints.crossAxisExtent >= 860
                            ? 3
                            : (constraints.crossAxisExtent >= 540 ? 2 : 1);
                        return SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            mainAxisExtent: 110,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, i) => EditorialRecipeCard(
                              recipe: quickDishes[i],
                              compact: true,
                              onTap: () => _openRecipe(quickDishes[i]),
                              onToggleSave: () => _toggleSave(quickDishes[i]),
                            ),
                            childCount: quickDishes.length,
                          ),
                        );
                      },
                    ),
                  ),
                ],

                // Section 3: Browse by Meal Time (wrapped chips, never clipped!) + Photo Grid
                SliverPadding(
                  padding:
                      EdgeInsets.fromLTRB(horizontalPad, 0, horizontalPad, 14),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selectedCategory == 'All'
                              ? 'From the Dapur (${filtered.length})'
                              : '$selectedCategory Dishes (${filtered.length})',
                          style: DapurTheme.display(context, size: 22),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: categories.map((category) {
                            final selected = category == selectedCategory;
                            return ChoiceChip(
                              label: Text(category),
                              selected: selected,
                              showCheckmark: false,
                              mouseCursor: SystemMouseCursors.click,
                              onSelected: (_) =>
                                  setState(() => selectedCategory = category),
                              selectedColor: DapurColors.terracotta,
                              backgroundColor: context.cardBg,
                              side: BorderSide(
                                color: selected
                                    ? DapurColors.terracotta
                                    : context.hairline,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(DapurRadii.control),
                              ),
                              labelStyle: TextStyle(
                                color: selected ? Colors.white : context.ink,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                fontSize: 13.5,
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),

                if (filtered.isEmpty)
                  SliverPadding(
                    padding: EdgeInsets.all(horizontalPad),
                    sliver: SliverToBoxAdapter(
                      child: _StatusPane(
                        icon: Icons.filter_alt_off_outlined,
                        title: 'No $selectedCategory dishes yet',
                        detail: 'Switch back to All to browse the full catalog.',
                        actionLabel: 'Show all recipes',
                        onAction: () =>
                            setState(() => selectedCategory = 'All'),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                        horizontalPad, 4, horizontalPad, 32),
                    sliver: SliverLayoutBuilder(
                      builder: (context, constraints) {
                        final cols = constraints.crossAxisExtent >= 880
                            ? 3
                            : (constraints.crossAxisExtent >= 540 ? 2 : 1);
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
                              recipe: filtered[i],
                              onTap: () => _openRecipe(filtered[i]),
                              onToggleSave: () => _toggleSave(filtered[i]),
                            ),
                            childCount: filtered.length,
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EditorialIntroHeader extends StatelessWidget {
  final int totalRecipes;
  final VoidCallback? onOpenCatalog;
  final VoidCallback onPickRandom;

  const _EditorialIntroHeader({
    required this.totalRecipes,
    required this.onOpenCatalog,
    required this.onPickRandom,
  });

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= DapurBreakpoints.tablet;

    final actions = Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        if (onOpenCatalog != null)
          OutlinedButton.icon(
            onPressed: onOpenCatalog,
            icon: const Icon(Icons.search_rounded, size: 18),
            label: Text('Search $totalRecipes recipes'),
          ),
        FilledButton.icon(
          onPressed: onPickRandom,
          icon: const Icon(Icons.shuffle_rounded, size: 18),
          label: const Text('Pick a random dish'),
        ),
      ],
    );

    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'What is simmering today?',
                  style: DapurTheme.display(context, size: 32),
                ),
                const SizedBox(height: 6),
                Text(
                  'Everyday Malaysian lauk, street staples, and quick comfort meals.',
                  style: TextStyle(fontSize: 15, color: context.mutedInk),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          actions,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'What is simmering today?',
          style: DapurTheme.display(context, size: 26),
        ),
        const SizedBox(height: 6),
        Text(
          'Everyday Malaysian lauk, street staples, and quick comfort meals.',
          style: TextStyle(fontSize: 14, color: context.mutedInk),
        ),
        const SizedBox(height: 14),
        actions,
      ],
    );
  }
}

class _SpotlightHeroCard extends StatelessWidget {
  final Recipe recipe;
  final VoidCallback onRead;
  final VoidCallback onToggleSave;

  const _SpotlightHeroCard({
    required this.recipe,
    required this.onRead,
    required this.onToggleSave,
  });

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 760;

    final details = Padding(
      padding: EdgeInsets.all(wide ? 28 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: context.subtleBg,
              borderRadius: BorderRadius.circular(DapurRadii.tag),
            ),
            child: Text(
              'Kitchen Classic · ${recipe.cuisine.isNotEmpty ? recipe.cuisine : 'Malaysian'}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: context.accentInk,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            recipe.name,
            style: DapurTheme.display(context, size: wide ? 28 : 23),
          ),
          const SizedBox(height: 10),
          Text(
            '${recipe.ingredients.length} ingredients · ${recipe.steps.length} guided steps · ${recipe.duration} min prep & cook',
            style: TextStyle(
              fontSize: 14,
              height: 1.45,
              color: context.mutedInk,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton(
                onPressed: onRead,
                child: const Text('Read full recipe'),
              ),
              OutlinedButton.icon(
                onPressed: onToggleSave,
                icon: Icon(
                  recipe.isFavorite
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  size: 18,
                ),
                label: Text(recipe.isFavorite ? 'Saved' : 'Save recipe'),
              ),
            ],
          ),
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(DapurRadii.card),
        border: Border.all(color: context.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: wide
          ? IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 5,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 260),
                      child: RecipeImage(
                        recipe.imageUrl,
                        semanticLabel: 'Featured photo of ${recipe.name}',
                      ),
                    ),
                  ),
                  Expanded(flex: 6, child: details),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: RecipeImage(
                    recipe.imageUrl,
                    semanticLabel: 'Featured photo of ${recipe.name}',
                  ),
                ),
                details,
              ],
            ),
    );
  }
}

class _LoadingPane extends StatelessWidget {
  final String label;
  const _LoadingPane({required this.label});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: DapurColors.terracotta),
            const SizedBox(height: 16),
            Text(label, style: TextStyle(color: context.mutedInk)),
          ],
        ),
      ),
    );
  }
}

class _StatusPane extends StatelessWidget {
  final IconData icon;
  final String title;
  final String detail;
  final String actionLabel;
  final VoidCallback onAction;

  const _StatusPane({
    required this.icon,
    required this.title,
    required this.detail,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 42, color: context.accentInk),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: DapurTheme.display(context, size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                detail,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: context.mutedInk),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: onAction,
                child: Text(actionLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
