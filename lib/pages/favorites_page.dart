import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/recipe.dart';
import '../theme/dapur_theme.dart';
import '../widgets/editorial_recipe_card.dart';
import 'recipe_detail_page.dart';

class FavoritesPage extends StatefulWidget {
  final VoidCallback? onBrowse;

  const FavoritesPage({super.key, this.onBrowse});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  late Stream<List<Map<String, dynamic>>> _stream = _createStream();

  Stream<List<Map<String, dynamic>>> _createStream() {
    return Supabase.instance.client
        .from('recipes')
        .stream(primaryKey: ['id']).eq('is_favorite', true);
  }

  Future<void> _removeSaved(BuildContext context, Recipe recipe) async {
    final table = Supabase.instance.client.from('recipes');
    await table.update({'is_favorite': false}).eq('id', recipe.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Removed ${recipe.name} from saved recipes.'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            table.update({'is_favorite': true}).eq('id', recipe.id);
          },
        ),
      ),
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
        child: StreamBuilder<List<Map<String, dynamic>>>(
          stream: _stream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline_rounded,
                          size: 42, color: context.accentInk),
                      const SizedBox(height: 12),
                      Text(
                        'Could not load saved recipes',
                        style: DapurTheme.display(context, size: 20),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Check your connection and try reloading.',
                        style: TextStyle(color: context.mutedInk),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () =>
                            setState(() => _stream = _createStream()),
                        child: const Text('Reload saved recipes'),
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
                    const SizedBox(height: 14),
                    Text('Loading saved recipes...',
                        style: TextStyle(color: context.mutedInk)),
                  ],
                ),
              );
            }

            final saved = snapshot.data!.map(Recipe.fromMap).toList();

            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    pad,
                    width >= DapurBreakpoints.tablet ? 28 : 20,
                    pad,
                    16,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Saved Recipes',
                          style: DapurTheme.display(
                            context,
                            size: width >= DapurBreakpoints.tablet ? 30 : 24,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          saved.isEmpty
                              ? 'Bookmark dishes you want to cook this week.'
                              : '${saved.length} bookmarked dish${saved.length == 1 ? '' : 'es'} ready for the kitchen.',
                          style:
                              TextStyle(fontSize: 14, color: context.mutedInk),
                        ),
                      ],
                    ),
                  ),
                ),
                if (saved.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 380),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: context.subtleBg,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.bookmark_border_rounded,
                                  size: 30,
                                  color: context.accentInk,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Your recipe box is empty',
                                textAlign: TextAlign.center,
                                style: DapurTheme.display(context, size: 22),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Tap the bookmark icon on any recipe card to keep your go-to dishes in one place.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.45,
                                  color: context.mutedInk,
                                ),
                              ),
                              if (widget.onBrowse != null) ...[
                                const SizedBox(height: 20),
                                FilledButton.icon(
                                  onPressed: widget.onBrowse,
                                  icon: const Icon(Icons.menu_book_rounded,
                                      size: 18),
                                  label: const Text('Browse Malaysian recipes'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(pad, 4, pad, 32),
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
                            (context, i) {
                              final recipe = saved[i];
                              return EditorialRecipeCard(
                                recipe: recipe,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        RecipeDetailPage(recipeId: recipe.id),
                                  ),
                                ),
                                onToggleSave: () =>
                                    _removeSaved(context, recipe),
                              );
                            },
                            childCount: saved.length,
                          ),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
