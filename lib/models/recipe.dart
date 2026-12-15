import 'package:cloud_firestore/cloud_firestore.dart';

class Ingredient {
  final String name;
  final String quantity;
  final String icon;

  Ingredient({
    required this.name,
    required this.quantity,
    required this.icon,
  });

  factory Ingredient.fromMap(Map<String, dynamic> map) {
    return Ingredient(
      name: map['name'] ?? '',
      quantity: map['quantity'] ?? '',
      icon: map['icon'] ?? '🍽️',
    );
  }

  /// Scales the leading number in [quantity] (e.g. "300g", "1/2 bird", "1.5 cups").
  String scaledQuantity(int servings) {
    if (servings == 1) return quantity;
    final match = RegExp(r'^\s*(\d+)\s*/\s*(\d+)|^\s*(\d+(?:\.\d+)?)').firstMatch(quantity);
    if (match == null) return '$quantity × $servings';
    double value;
    if (match.group(1) != null) {
      value = int.parse(match.group(1)!) / int.parse(match.group(2)!);
    } else {
      value = double.parse(match.group(3)!);
    }
    final scaled = value * servings;
    final text = scaled == scaled.roundToDouble()
        ? scaled.toInt().toString()
        : scaled.toStringAsFixed(1);
    return text + quantity.substring(match.end);
  }
}

class Recipe {
  final String id;
  final String name;
  final int calories;
  final int duration;
  final double rating;
  final int reviews;
  final String imageUrl;
  final String category;
  final String cuisine;
  final String difficulty;
  final List<String> steps;
  bool isFavorite;
  final List<Ingredient> ingredients;

  Recipe({
    required this.id,
    required this.name,
    required this.calories,
    required this.duration,
    required this.rating,
    required this.reviews,
    required this.imageUrl,
    this.category = '',
    this.cuisine = '',
    this.difficulty = '',
    this.steps = const [],
    this.isFavorite = false,
    required this.ingredients,
  });

  factory Recipe.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final ingredientsFromDb = data['ingredients'] as List<dynamic>? ?? [];
    final stepsFromDb = data['steps'] as List<dynamic>? ?? [];

    return Recipe(
      id: doc.id,
      name: data['name'] ?? 'No Name',
      calories: (data['calories'] ?? 0).toInt(),
      duration: (data['duration'] ?? 0).toInt(),
      rating: (data['rating'] ?? 0.0).toDouble(),
      reviews: (data['reviews'] ?? 0).toInt(),
      // Firestore stores the photo under `image`; keep `imageUrl` as a fallback.
      imageUrl: data['image'] ?? data['imageUrl'] ?? '',
      category: data['category'] ?? '',
      cuisine: data['cuisine'] ?? '',
      difficulty: data['difficulty'] ?? '',
      steps: stepsFromDb.map((s) => s.toString()).toList(),
      isFavorite: data['isFavorite'] ?? false,
      ingredients: ingredientsFromDb
          .map((i) => Ingredient.fromMap(Map<String, dynamic>.from(i)))
          .toList(),
    );
  }
}
