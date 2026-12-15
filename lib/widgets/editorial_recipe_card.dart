import 'package:flutter/material.dart';
import '../models/recipe.dart';
import '../theme/dapur_theme.dart';
import 'recipe_image.dart';

/// Shared editorial recipe card used across Discover, Catalog, and Saved views.
/// Text always sits on a solid surface (never over variable-brightness photos)
/// so WCAG AA contrast (>= 7.15:1) holds for every dish photo.
class EditorialRecipeCard extends StatelessWidget {
  final Recipe recipe;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;
  final bool compact;

  const EditorialRecipeCard({
    super.key,
    required this.recipe,
    required this.onTap,
    required this.onToggleSave,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return _CompactRowCard(
        recipe: recipe,
        onTap: onTap,
        onToggleSave: onToggleSave,
      );
    }

    final isQuick = recipe.duration > 0 && recipe.duration <= 20;

    return Material(
      color: context.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DapurRadii.card),
        side: BorderSide(color: context.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 10,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RecipeImage(
                    recipe.imageUrl,
                    semanticLabel: 'Photo of ${recipe.name}',
                  ),
                  if (isQuick)
                    Positioned(
                      left: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: context.pandanBg,
                          borderRadius: BorderRadius.circular(DapurRadii.tag),
                          border: Border.all(
                            color: context.pandanFg.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Text(
                          '${recipe.duration} min',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: context.pandanFg,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: _BookmarkButton(
                      isSaved: recipe.isFavorite,
                      recipeName: recipe.name,
                      onTap: onToggleSave,
                      elevated: true,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (recipe.cuisine.isNotEmpty || recipe.category.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        [
                          if (recipe.cuisine.isNotEmpty) recipe.cuisine,
                          if (recipe.category.isNotEmpty) recipe.category,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.accentInk,
                        ),
                      ),
                    ),
                  Text(
                    recipe.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: DapurTheme.display(
                      context,
                      size: 18,
                      weight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.schedule_rounded,
                          size: 15, color: context.mutedInk),
                      const SizedBox(width: 4),
                      Text(
                        '${recipe.duration} min',
                        style: TextStyle(fontSize: 12.5, color: context.mutedInk),
                      ),
                      const SizedBox(width: 12),
                      Icon(Icons.local_fire_department_outlined,
                          size: 15, color: context.mutedInk),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          '${recipe.calories} kcal${recipe.difficulty.isNotEmpty ? ' · ${recipe.difficulty}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              TextStyle(fontSize: 12.5, color: context.mutedInk),
                        ),
                      ),
                    ],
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

class _CompactRowCard extends StatelessWidget {
  final Recipe recipe;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;

  const _CompactRowCard({
    required this.recipe,
    required this.onTap,
    required this.onToggleSave,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DapurRadii.card),
        side: BorderSide(color: context.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(DapurRadii.control),
                child: RecipeImage(
                  recipe.imageUrl,
                  semanticLabel: 'Photo of ${recipe.name}',
                  width: 88,
                  height: 88,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (recipe.cuisine.isNotEmpty || recipe.category.isNotEmpty)
                      Text(
                        [
                          if (recipe.cuisine.isNotEmpty) recipe.cuisine,
                          if (recipe.category.isNotEmpty) recipe.category,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.accentInk,
                        ),
                      ),
                    const SizedBox(height: 2),
                    Text(
                      recipe.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: DapurTheme.display(
                        context,
                        size: 17,
                        weight: FontWeight.w600,
                        height: 1.22,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${recipe.duration} min · ${recipe.calories} kcal${recipe.difficulty.isNotEmpty ? ' · ${recipe.difficulty}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: context.mutedInk),
                    ),
                  ],
                ),
              ),
              _BookmarkButton(
                isSaved: recipe.isFavorite,
                recipeName: recipe.name,
                onTap: onToggleSave,
                elevated: false,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookmarkButton extends StatelessWidget {
  final bool isSaved;
  final String recipeName;
  final VoidCallback onTap;
  final bool elevated;

  const _BookmarkButton({
    required this.isSaved,
    required this.recipeName,
    required this.onTap,
    required this.elevated,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: elevated ? context.cardBg.withValues(alpha: 0.94) : Colors.transparent,
      shape: const CircleBorder(),
      elevation: elevated ? 1 : 0,
      child: IconButton(
        mouseCursor: SystemMouseCursors.click,
        tooltip: isSaved
            ? 'Remove $recipeName from saved'
            : 'Save $recipeName',
        onPressed: onTap,
        icon: Icon(
          isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          color: isSaved ? DapurColors.terracotta : context.ink,
          size: 21,
        ),
      ),
    );
  }
}
