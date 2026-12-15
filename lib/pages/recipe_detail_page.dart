import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../app_settings.dart';
import '../models/recipe.dart';
import '../widgets/recipe_image.dart';

class RecipeDetailPage extends StatefulWidget {
  final String recipeId;

  const RecipeDetailPage({Key? key, required this.recipeId}) : super(key: key);

  @override
  State<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _RecipeDetailPageState extends State<RecipeDetailPage> {
  int servings = 1;
  late final Stream<List<Map<String, dynamic>>> _stream = Supabase
      .instance.client
      .from('recipes')
      .stream(primaryKey: ['id']).eq('id', widget.recipeId);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    return Scaffold(
      backgroundColor: theme.cardColor,
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _status(context, 'Could not load this recipe.');
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.data!.isEmpty) {
            return _status(context, 'Recipe not found.');
          }
          final recipe = Recipe.fromMap(snapshot.data!.first);

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 280,
                pinned: true,
                backgroundColor: theme.cardColor,
                foregroundColor: onSurface,
                leading: Padding(
                  padding: const EdgeInsets.all(8),
                  child: _CircleButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Back',
                    onTap: () => Navigator.pop(context),
                  ),
                ),
                actions: [
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: _CircleButton(
                      icon: recipe.isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: recipe.isFavorite ? Colors.red : null,
                      tooltip: recipe.isFavorite
                          ? 'Remove from favorites'
                          : 'Add to favorites',
                      onTap: () => Supabase.instance.client
                          .from('recipes')
                          .update({'is_favorite': !recipe.isFavorite})
                          .eq('id', recipe.id),
                    ),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: RecipeImage(recipe.imageUrl),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Text(
                      recipe.name,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      children: [
                        _info(Icons.local_fire_department, '${recipe.calories} Cal'),
                        _info(Icons.access_time, '${recipe.duration} Min'),
                        _info(Icons.star, '${recipe.rating}/5 (${recipe.reviews})',
                            color: Colors.amber[700]),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final tag in [recipe.cuisine, recipe.category, recipe.difficulty])
                          if (tag.isNotEmpty) _tag(tag),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Ingredients header with servings stepper on the same row
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Ingredients',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: onSurface,
                            ),
                          ),
                        ),
                        Text('Servings', style: TextStyle(color: onSurface.withValues(alpha: 0.7))),
                        const SizedBox(width: 8),
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey[300]!),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                tooltip: 'Fewer servings',
                                visualDensity: VisualDensity.compact,
                                onPressed: servings > 1
                                    ? () => setState(() => servings--)
                                    : null,
                                icon: const Icon(Icons.remove, size: 18),
                                color: const Color(brandColor),
                              ),
                              Text(
                                '$servings',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              IconButton(
                                tooltip: 'More servings',
                                visualDensity: VisualDensity.compact,
                                onPressed: servings < 20
                                    ? () => setState(() => servings++)
                                    : null,
                                icon: const Icon(Icons.add, size: 18),
                                color: const Color(brandColor),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ...recipe.ingredients.map((ingredient) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: theme.dividerColor.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.center,
                                child: Text(ingredient.icon,
                                    style: const TextStyle(fontSize: 24)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  ingredient.name,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: onSurface,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  ingredient.scaledQuantity(servings),
                                  textAlign: TextAlign.right,
                                  style: TextStyle(fontSize: 13, color: onSurface.withValues(alpha: 0.7)),
                                ),
                              ),
                            ],
                          ),
                        )),

                    if (recipe.steps.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Text(
                        'Steps',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: onSurface,
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (var i = 0; i < recipe.steps.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 13,
                                backgroundColor: const Color(brandColor),
                                child: Text(
                                  '${i + 1}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  recipe.steps[i],
                                  style: TextStyle(
                                    fontSize: 15,
                                    height: 1.45,
                                    color: onSurface.withValues(alpha: 0.9),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _status(BuildContext context, String text) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(child: Center(child: Text(text))),
        ],
      ),
    );
  }

  Widget _info(IconData icon, String text, {Color? color}) {
    final muted = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.75);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color ?? muted),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(fontSize: 14, color: muted)),
      ],
    );
  }

  Widget _tag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F1EB),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, color: Color(0xFF8B4A1C)),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? color;

  const _CircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).cardColor,
      shape: const CircleBorder(),
      elevation: 2,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, color: color ?? Theme.of(context).colorScheme.onSurface, size: 20),
      ),
    );
  }
}
