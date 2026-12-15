import 'dart:math';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../app_settings.dart';
import '../models/recipe.dart';
import '../widgets/recipe_image.dart';
import 'recipe_detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String selectedCategory = 'All';
  String query = '';
  final List<String> categories = [
    'All',
    'Breakfast',
    'Lunch',
    'Dinner',
    'Snack',
    'Side Dish',
  ];
  final _stream = Supabase.instance.client
      .from('recipes')
      .stream(primaryKey: ['id']);

  void _openRecipe(Recipe recipe) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RecipeDetailPage(recipeId: recipe.id)),
    );
  }

  void _toggleFavorite(Recipe recipe) {
    Supabase.instance.client
        .from('recipes')
        .update({'is_favorite': !recipe.isFavorite})
        .eq('id', recipe.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<List<Map<String, dynamic>>>(
          stream: _stream,
          builder: (context, snapshot) {
            final all = snapshot.hasData
                ? snapshot.data!.map(Recipe.fromMap).toList()
                : <Recipe>[];
            final filtered = all.where((r) {
              final matchesCategory =
                  selectedCategory == 'All' || r.category == selectedCategory;
              final matchesQuery =
                  query.isEmpty || r.name.toLowerCase().contains(query);
              return matchesCategory && matchesQuery;
            }).toList();
            final quick = filtered.where((r) => r.duration <= 20).toList();

            return ListView(
              padding: const EdgeInsets.symmetric(vertical: 20),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'What are you\ncooking today?',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: onSurface,
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Search
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    onChanged: (v) =>
                        setState(() => query = v.trim().toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Search any recipe',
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
                const SizedBox(height: 20),

                // Banner
                if (query.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(brandColor),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Cook the best\nrecipes at home',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    height: 1.3,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                ElevatedButton(
                                  onPressed: all.isEmpty
                                      ? null
                                      : () => _openRecipe(
                                          all[Random().nextInt(all.length)]),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: const Color(brandColor),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: const Text(
                                    'Surprise me',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Text('🍛', style: TextStyle(fontSize: 64)),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 25),

                // Categories
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Categories',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final c = categories[i];
                      final selected = c == selectedCategory;
                      return ChoiceChip(
                        label: Text(c),
                        selected: selected,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => selectedCategory = c),
                        selectedColor: const Color(brandColor),
                        backgroundColor: theme.cardColor,
                        side: BorderSide.none,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : onSurface.withValues(alpha: 0.75),
                          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 25),

                if (snapshot.hasError)
                  const _Message('Could not load recipes. Check your connection.')
                else if (!snapshot.hasData)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (filtered.isEmpty)
                  const _Message('No recipes match your search.')
                else ...[
                  if (quick.isNotEmpty) ...[
                    const _SectionTitle('Quick & Easy (20 min or less)'),
                    SizedBox(
                      height: 215,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: quick.length,
                        itemBuilder: (context, i) => RecipeCard(
                          recipe: quick[i],
                          onTap: () => _openRecipe(quick[i]),
                          onFavoriteToggle: () => _toggleFavorite(quick[i]),
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),
                  ],
                  _SectionTitle(selectedCategory == 'All'
                      ? 'All recipes (${filtered.length})'
                      : '$selectedCategory (${filtered.length})'),
                  ...filtered.map((r) => Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        child: RecipeListTile(
                          recipe: r,
                          onTap: () => _openRecipe(r),
                          onFavoriteToggle: () => _toggleFavorite(r),
                        ),
                      )),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final String text;
  const _Message(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.grey[700]),
      ),
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  final bool isFavorite;
  final VoidCallback onTap;
  const _FavoriteButton({required this.isFavorite, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.cardColor,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
        visualDensity: VisualDensity.compact,
        onPressed: onTap,
        icon: Icon(
          isFavorite ? Icons.favorite : Icons.favorite_border,
          color: isFavorite ? Colors.red : theme.colorScheme.onSurface.withValues(alpha: 0.7),
          size: 20,
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  final Recipe recipe;
  const _Meta(this.recipe);

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65);
    final style = TextStyle(fontSize: 12, color: muted);
    return Row(
      children: [
        Icon(Icons.local_fire_department, size: 14, color: muted),
        const SizedBox(width: 3),
        Text('${recipe.calories} Cal', style: style),
        const SizedBox(width: 12),
        Icon(Icons.access_time, size: 14, color: muted),
        const SizedBox(width: 3),
        Text('${recipe.duration} Min', style: style),
      ],
    );
  }
}

class RecipeCard extends StatelessWidget {
  final Recipe recipe;
  final VoidCallback onTap;
  final VoidCallback onFavoriteToggle;

  const RecipeCard({
    Key? key,
    required this.recipe,
    required this.onTap,
    required this.onFavoriteToggle,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 170,
      margin: const EdgeInsets.only(right: 14),
      child: Material(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  RecipeImage(recipe.imageUrl, height: 130, width: double.infinity),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: _FavoriteButton(
                      isFavorite: recipe.isFavorite,
                      onTap: onFavoriteToggle,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _Meta(recipe),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RecipeListTile extends StatelessWidget {
  final Recipe recipe;
  final VoidCallback onTap;
  final VoidCallback onFavoriteToggle;

  const RecipeListTile({
    Key? key,
    required this.recipe,
    required this.onTap,
    required this.onFavoriteToggle,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            RecipeImage(recipe.imageUrl, width: 84, height: 84),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _Meta(recipe),
                ],
              ),
            ),
            IconButton(
              tooltip: recipe.isFavorite ? 'Remove from favorites' : 'Add to favorites',
              onPressed: onFavoriteToggle,
              icon: Icon(
                recipe.isFavorite ? Icons.favorite : Icons.favorite_border,
                color: recipe.isFavorite ? Colors.red : Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
