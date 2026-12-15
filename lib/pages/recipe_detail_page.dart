import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/recipe.dart';
import '../theme/dapur_theme.dart';
import '../widgets/ingredient_badge.dart';
import '../widgets/recipe_image.dart';

class RecipeDetailPage extends StatefulWidget {
  final String recipeId;

  const RecipeDetailPage({super.key, required this.recipeId});

  @override
  State<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _RecipeDetailPageState extends State<RecipeDetailPage> {
  int servings = 1;
  final Set<int> _completedSteps = {};

  late Stream<List<Map<String, dynamic>>> _stream = _createStream();

  Stream<List<Map<String, dynamic>>> _createStream() {
    return Supabase.instance.client
        .from('recipes')
        .stream(primaryKey: ['id']).eq('id', widget.recipeId);
  }

  Future<void> _toggleSave(Recipe recipe) async {
    await Supabase.instance.client
        .from('recipes')
        .update({'is_favorite': !recipe.isFavorite}).eq('id', recipe.id);
  }

  void _toggleStep(int index) {
    setState(() {
      if (_completedSteps.contains(index)) {
        _completedSteps.remove(index);
      } else {
        _completedSteps.add(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final twoPane = width >= 940;
    final pad = width >= DapurBreakpoints.desktop
        ? 36.0
        : (width >= DapurBreakpoints.tablet ? 24.0 : 16.0);

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.surfaceBg,
            border: Border(bottom: BorderSide(color: context.hairline)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: pad > 20 ? 20 : 8),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_rounded, size: 19),
                    label: const Text('Back to recipes'),
                  ),
                  const Spacer(),
                  StreamBuilder<List<Map<String, dynamic>>>(
                    stream: _stream,
                    builder: (context, snapshot) {
                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      final recipe = Recipe.fromMap(snapshot.data!.first);
                      return OutlinedButton.icon(
                        onPressed: () => _toggleSave(recipe),
                        icon: Icon(
                          recipe.isFavorite
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          size: 18,
                          color: recipe.isFavorite
                              ? DapurColors.terracotta
                              : context.ink,
                        ),
                        label: Text(recipe.isFavorite ? 'Saved' : 'Save recipe'),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _detailStatus(
              context,
              title: 'Could not load this recipe',
              detail: 'Check your connection and reload.',
              onRetry: () => setState(() => _stream = _createStream()),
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
                  Text('Opening recipe...',
                      style: TextStyle(color: context.mutedInk)),
                ],
              ),
            );
          }
          if (snapshot.data!.isEmpty) {
            return _detailStatus(
              context,
              title: 'Recipe not found',
              detail: 'This dish may have been removed from the catalog.',
            );
          }

          final recipe = Recipe.fromMap(snapshot.data!.first);

          if (twoPane) {
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(pad, 28, pad, 40),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 390,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _HeroPhotoCard(recipe: recipe),
                            const SizedBox(height: 20),
                            _IngredientsSection(
                              recipe: recipe,
                              servings: servings,
                              onDecrement: servings > 1
                                  ? () => setState(() => servings--)
                                  : null,
                              onIncrement: servings < 20
                                  ? () => setState(() => servings++)
                                  : null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 32),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _TitleAndMetaBlock(recipe: recipe, large: true),
                            const SizedBox(height: 24),
                            _StepsSection(
                              recipe: recipe,
                              completedSteps: _completedSteps,
                              onToggleStep: _toggleStep,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          // Mobile & Tablet (< 940px): clean single-column editorial flow
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(pad, 18, pad, 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _HeroPhotoCard(recipe: recipe),
                    const SizedBox(height: 18),
                    _TitleAndMetaBlock(recipe: recipe, large: false),
                    const SizedBox(height: 22),
                    _IngredientsSection(
                      recipe: recipe,
                      servings: servings,
                      onDecrement: servings > 1
                          ? () => setState(() => servings--)
                          : null,
                      onIncrement: servings < 20
                          ? () => setState(() => servings++)
                          : null,
                    ),
                    const SizedBox(height: 24),
                    _StepsSection(
                      recipe: recipe,
                      completedSteps: _completedSteps,
                      onToggleStep: _toggleStep,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _detailStatus(
    BuildContext context, {
    required String title,
    required String detail,
    VoidCallback? onRetry,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: DapurTheme.display(context, size: 22)),
            const SizedBox(height: 8),
            Text(detail, style: TextStyle(color: context.mutedInk)),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onRetry,
                child: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeroPhotoCard extends StatelessWidget {
  final Recipe recipe;
  const _HeroPhotoCard({required this.recipe});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(DapurRadii.card),
        border: Border.all(color: context.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: RecipeImage(
          recipe.imageUrl,
          semanticLabel: 'Hero photo of ${recipe.name}',
        ),
      ),
    );
  }
}

class _TitleAndMetaBlock extends StatelessWidget {
  final Recipe recipe;
  final bool large;

  const _TitleAndMetaBlock({required this.recipe, required this.large});

  @override
  Widget build(BuildContext context) {
    final tags = [
      if (recipe.cuisine.isNotEmpty) recipe.cuisine,
      if (recipe.category.isNotEmpty) recipe.category,
      if (recipe.difficulty.isNotEmpty) recipe.difficulty,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (tags.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: tags
                .map(
                  (t) => Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: context.subtleBg,
                      borderRadius: BorderRadius.circular(DapurRadii.tag),
                    ),
                    child: Text(
                      t,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: context.accentInk,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
        ],
        Text(
          recipe.name,
          style: DapurTheme.display(context, size: large ? 34 : 26),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(DapurRadii.control),
            border: Border.all(color: context.hairline),
          ),
          child: Wrap(
            spacing: 20,
            runSpacing: 10,
            children: [
              _StatItem(
                icon: Icons.schedule_rounded,
                label: '${recipe.duration} min',
              ),
              _StatItem(
                icon: Icons.local_fire_department_outlined,
                label: '${recipe.calories} kcal',
              ),
              if (recipe.reviews > 0)
                _StatItem(
                  icon: Icons.reviews_outlined,
                  label: '${recipe.rating}/5 (${recipe.reviews} reviews)',
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StatItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: context.accentInk),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: context.ink,
          ),
        ),
      ],
    );
  }
}

class _IngredientsSection extends StatelessWidget {
  final Recipe recipe;
  final int servings;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  const _IngredientsSection({
    required this.recipe,
    required this.servings,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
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
                  'Ingredients (${recipe.ingredients.length})',
                  style: DapurTheme.display(context, size: 20),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: context.subtleBg,
                  borderRadius: BorderRadius.circular(DapurRadii.control),
                  border: Border.all(color: context.hairline),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Decrease servings',
                      onPressed: onDecrement,
                      icon: const Icon(Icons.remove_rounded, size: 18),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        '$servings serving${servings == 1 ? '' : 's'}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: context.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Increase servings',
                      onPressed: onIncrement,
                      icon: const Icon(Icons.add_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < recipe.ingredients.length; i++) ...[
            if (i > 0) Divider(color: context.hairline, height: 18),
            Row(
              children: [
                IngredientBadge(ingredientName: recipe.ingredients[i].name),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    recipe.ingredients[i].name,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: context.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    recipe.ingredients[i].scaledQuantity(servings),
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: context.mutedInk,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StepsSection extends StatelessWidget {
  final Recipe recipe;
  final Set<int> completedSteps;
  final ValueChanged<int> onToggleStep;

  const _StepsSection({
    required this.recipe,
    required this.completedSteps,
    required this.onToggleStep,
  });

  @override
  Widget build(BuildContext context) {
    if (recipe.steps.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: context.cardBg,
          borderRadius: BorderRadius.circular(DapurRadii.card),
          border: Border.all(color: context.hairline),
        ),
        child: Text(
          'No step-by-step instructions recorded for this recipe yet.',
          style: TextStyle(color: context.mutedInk),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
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
                  'Preparation Steps',
                  style: DapurTheme.display(context, size: 21),
                ),
              ),
              Text(
                '${completedSteps.length}/${recipe.steps.length} done',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.mutedInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Tap any step as you cook to mark your place.',
            style: TextStyle(fontSize: 13, color: context.mutedInk),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < recipe.steps.length; i++) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: completedSteps.contains(i)
                    ? context.subtleBg.withValues(alpha: 0.65)
                    : Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(DapurRadii.control),
                  side: BorderSide(color: context.hairline),
                ),
                child: InkWell(
                  mouseCursor: SystemMouseCursors.click,
                  borderRadius: BorderRadius.circular(DapurRadii.control),
                  onTap: () => onToggleStep(i),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: completedSteps.contains(i)
                                ? context.pandanBg
                                : DapurColors.terracotta,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: completedSteps.contains(i)
                              ? Icon(Icons.check_rounded,
                                  size: 17, color: context.pandanFg)
                              : Text(
                                  '${i + 1}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            recipe.steps[i],
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.5,
                              color: completedSteps.contains(i)
                                  ? context.mutedInk
                                  : context.ink,
                              decoration: completedSteps.contains(i)
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
