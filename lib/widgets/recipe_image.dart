import 'package:flutter/material.dart';

/// Shows a recipe photo from a URL or a bundled asset, with a neutral placeholder.
class RecipeImage extends StatelessWidget {
  final String source;
  final double? width;
  final double? height;
  final BoxFit fit;

  const RecipeImage(
    this.source, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => Container(
          width: width,
          height: height,
          color: const Color(0xFFEFE6DD),
          alignment: Alignment.center,
          child: const Icon(Icons.restaurant, color: Color(0xFFB86428), size: 32),
        );

    if (source.isEmpty) return placeholder();

    if (source.startsWith('http')) {
      return Image.network(
        source,
        width: width,
        height: height,
        fit: fit,
        // Firebase Storage has no CORS headers; fall back to an <img> element on web.
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : placeholder(),
        errorBuilder: (context, error, stack) => placeholder(),
      );
    }

    return Image.asset(
      source,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (context, error, stack) => placeholder(),
    );
  }
}
