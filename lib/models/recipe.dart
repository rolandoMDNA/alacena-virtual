import 'enums.dart';

class RecipeIngredient {
  const RecipeIngredient({
    required this.catalogProductId,
    required this.name,
    required this.quantity,
    required this.unit,
    this.optional = false,
  });

  final String catalogProductId;
  final String name;
  final double quantity;
  final MeasurementUnit unit;
  final bool optional;

  Map<String, dynamic> toJson() => {
        'catalogProductId': catalogProductId,
        'name': name,
        'quantity': quantity,
        'unit': unit.name,
        'optional': optional,
      };

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) {
    return RecipeIngredient(
      catalogProductId: json['catalogProductId'] as String,
      name: json['name'] as String,
      quantity: (json['quantity'] as num).toDouble(),
      unit: MeasurementUnit.fromName(json['unit'] as String?),
      optional: (json['optional'] as bool?) ?? false,
    );
  }
}

class Recipe {
  const Recipe({
    required this.id,
    required this.title,
    required this.emoji,
    required this.prepMinutes,
    required this.servings,
    required this.ingredients,
    required this.steps,
    this.tags = const [],
    this.isCustom = false,
  });

  final String id;
  final String title;
  final String emoji;
  final int prepMinutes;
  final int servings;
  final List<RecipeIngredient> ingredients;
  final List<String> steps;
  final List<String> tags;
  final bool isCustom;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'emoji': emoji,
        'prepMinutes': prepMinutes,
        'servings': servings,
        'ingredients': ingredients.map((e) => e.toJson()).toList(),
        'steps': steps,
        'tags': tags,
        'isCustom': isCustom,
      };

  factory Recipe.fromJson(Map<String, dynamic> json) {
    return Recipe(
      id: json['id'] as String,
      title: json['title'] as String,
      emoji: (json['emoji'] as String?) ?? '🍲',
      prepMinutes: (json['prepMinutes'] as num?)?.toInt() ?? 20,
      servings: (json['servings'] as num?)?.toInt() ?? 2,
      ingredients: (json['ingredients'] as List<dynamic>? ?? const [])
          .map((e) => RecipeIngredient.fromJson(e as Map<String, dynamic>))
          .toList(),
      steps: (json['steps'] as List<dynamic>? ?? const []).cast<String>(),
      tags: (json['tags'] as List<dynamic>? ?? const []).cast<String>(),
      isCustom: (json['isCustom'] as bool?) ?? true,
    );
  }
}
