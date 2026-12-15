import 'package:flutter/material.dart';
import '../theme/dapur_theme.dart';

/// Shows a recipe photo from a URL or bundled asset, reserving space cleanly
/// and providing an accessible semantic label.
class RecipeImage extends StatelessWidget {
  final String source;
  final String? semanticLabel;
  final double? width;
  final double? height;
  final BoxFit fit;

  const RecipeImage(
    this.source, {
    super.key,
    this.semanticLabel,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => Container(
          width: width,
          height: height,
          color: context.subtleBg,
          alignment: Alignment.center,
          child: Icon(Icons.restaurant_menu, color: context.accentInk, size: 28),
        );

    if (source.isEmpty) return placeholder();

    if (source.startsWith('http')) {
      return Image.network(
        source,
        semanticLabel: semanticLabel,
        width: width,
        height: height,
        fit: fit,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : placeholder(),
        errorBuilder: (context, error, stack) => placeholder(),
      );
    }

    return Image.asset(
      source,
      semanticLabel: semanticLabel,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (context, error, stack) => placeholder(),
    );
  }
}
