import 'package:flutter/material.dart';
import '../theme/dapur_theme.dart';

/// Deterministic culinary vector icon badge replacing raw Unicode emojis
/// (which render as '?' tofu boxes on several desktop/mobile web browsers).
class IngredientBadge extends StatelessWidget {
  final String ingredientName;

  const IngredientBadge({super.key, required this.ingredientName});

  static IconData iconFor(String rawName) {
    final n = rawName.toLowerCase();
    if (n.contains('egg') || n.contains('telur')) {
      return Icons.egg_alt_outlined;
    }
    if (n.contains('fish') ||
        n.contains('ikan') ||
        n.contains('sardin') ||
        n.contains('tuna') ||
        n.contains('prawn') ||
        n.contains('udang') ||
        n.contains('sotong') ||
        n.contains('seafood') ||
        n.contains('anchov') ||
        n.contains('bilis')) {
      return Icons.set_meal_outlined;
    }
    if (n.contains('rice') || n.contains('nasi') || n.contains('beras')) {
      return Icons.rice_bowl_outlined;
    }
    if (n.contains('noodle') ||
        n.contains('mee') ||
        n.contains('maggi') ||
        n.contains('pasta') ||
        n.contains('spaghetti') ||
        n.contains('fettucini') ||
        n.contains('makaroni') ||
        n.contains('kuey teow') ||
        n.contains('ramyeon') ||
        n.contains('wonton') ||
        n.contains('dumpling')) {
      return Icons.ramen_dining_outlined;
    }
    if (n.contains('chili') ||
        n.contains('chilli') ||
        n.contains('cili') ||
        n.contains('sambal') ||
        n.contains('pepper') ||
        n.contains('lada') ||
        n.contains('curry') ||
        n.contains('kari') ||
        n.contains('spice') ||
        n.contains('rempah')) {
      return Icons.local_fire_department_outlined;
    }
    if (n.contains('bread') ||
        n.contains('roti') ||
        n.contains('toast') ||
        n.contains('tortilla') ||
        n.contains('flour') ||
        n.contains('tepung') ||
        n.contains('pastry') ||
        n.contains('paratha')) {
      return Icons.bakery_dining_outlined;
    }
    if (n.contains('sauce') ||
        n.contains('sos') ||
        n.contains('kicap') ||
        n.contains('oil') ||
        n.contains('minyak') ||
        n.contains('milk') ||
        n.contains('santan') ||
        n.contains('coconut') ||
        n.contains('cream') ||
        n.contains('water') ||
        n.contains('air') ||
        n.contains('butter')) {
      return Icons.water_drop_outlined;
    }
    if (n.contains('chicken') ||
        n.contains('ayam') ||
        n.contains('beef') ||
        n.contains('daging') ||
        n.contains('meat') ||
        n.contains('sausage') ||
        n.contains('sosej')) {
      return Icons.dinner_dining_outlined;
    }
    return Icons.eco_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      excludeSemantics: true,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: context.subtleBg,
          borderRadius: BorderRadius.circular(DapurRadii.control),
        ),
        alignment: Alignment.center,
        child: Icon(
          iconFor(ingredientName),
          size: 20,
          color: context.accentInk,
        ),
      ),
    );
  }
}
