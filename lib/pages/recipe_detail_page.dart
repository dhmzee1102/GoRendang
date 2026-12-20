import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../l10n/recipe_translations.dart';
import '../models/recipe.dart';
import '../recipe_store.dart';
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
  final _store = RecipeStore.instance;

  @override
  void initState() {
    super.initState();
    _store.ensureStarted();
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
                    label: Text(context.tr('backToRecipes')),
                  ),
                  const Spacer(),
                  ListenableBuilder(
                    listenable: _store,
                    builder: (context, _) {
                      final recipe = _store.byId(widget.recipeId);
                      if (recipe == null) {
                        return const SizedBox.shrink();
                      }
                      return OutlinedButton.icon(
                        onPressed: () => _store.toggleSaved(recipe),
                        icon: Icon(
                          recipe.isFavorite
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          size: 18,
                          color: recipe.isFavorite
                              ? DapurColors.terracotta
                              : context.ink,
                        ),
                        label: Text(context.tr(recipe.isFavorite ? 'saved' : 'saveRecipe')),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          if (_store.error != null && _store.recipes.isEmpty) {
            return _detailStatus(
              context,
              title: context.tr('couldNotLoadRecipe'),
              detail: context.tr('checkConn'),
              onRetry: _store.reload,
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
                  Text(context.tr('openingRecipe'),
                      style: TextStyle(color: context.mutedInk)),
                ],
              ),
            );
          }
          final recipe = _store.byId(widget.recipeId);
          if (recipe == null) {
            return _detailStatus(
              context,
              title: context.tr('recipeNotFound'),
              detail: context.tr('removedDetail'),
            );
          }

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
                child: Text(context.tr('tryAgain')),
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
          semanticLabel: context.tr('heroPhoto', {'name': context.recipeName(recipe)}),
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
      if (recipe.cuisine.isNotEmpty) context.trv(recipe.cuisine),
      if (recipe.category.isNotEmpty) context.trv(recipe.category),
      if (recipe.difficulty.isNotEmpty) context.trv(recipe.difficulty),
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
          context.recipeName(recipe),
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
                label: context.tr('minutes', {'n': recipe.duration}),
              ),
              _StatItem(
                icon: Icons.local_fire_department_outlined,
                label: context.tr('kcal', {'n': recipe.calories}),
              ),
              if (recipe.reviews > 0)
                _StatItem(
                  icon: Icons.reviews_outlined,
                  label: context.tr('ratingReviews', {
                    'r': recipe.rating,
                    'n': recipe.reviews,
                  }),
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
    final localized = context.localized(recipe);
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
                  context.tr('ingredientsN', {'n': recipe.ingredients.length}),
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
                      tooltip: context.tr('decServ'),
                      onPressed: onDecrement,
                      icon: const Icon(Icons.remove_rounded, size: 18),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        context.trn('servingsN', servings),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: context.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('incServ'),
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
                    localized.ingredientName(i),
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
                    localized.ingredientQuantity(i, servings),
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
    final localized = context.localized(recipe);
    if (recipe.steps.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: context.cardBg,
          borderRadius: BorderRadius.circular(DapurRadii.card),
          border: Border.all(color: context.hairline),
        ),
        child: Text(
          context.tr('noSteps'),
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
                  context.tr('prepSteps'),
                  style: DapurTheme.display(context, size: 21),
                ),
              ),
              Text(
                context.tr('doneCount', {
                  'a': completedSteps.length,
                  'b': recipe.steps.length,
                }),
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
            context.tr('tapStep'),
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
                            localized.step(i),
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
