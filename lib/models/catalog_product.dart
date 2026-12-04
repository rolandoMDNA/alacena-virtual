import '../utils/text_normalizer.dart';
import 'enums.dart';

/// Producto del catálogo (precargado o creado manualmente por el usuario).
class CatalogProduct {
  const CatalogProduct({
    required this.id,
    required this.name,
    required this.emoji,
    required this.category,
    required this.defaultLocation,
    required this.defaultUnit,
    required this.defaultShelfLifeDays,
    required this.suggestedMinStock,
    required this.suggestedBuyQuantity,
    required this.estimatedDailyUse,
    this.keywords = const [],
    this.isCustom = false,
  });

  final String id;
  final String name;
  final String emoji;
  final ProductCategory category;
  final StorageLocation defaultLocation;
  final MeasurementUnit defaultUnit;
  final int defaultShelfLifeDays;
  final double suggestedMinStock;
  final double suggestedBuyQuantity;
  final double estimatedDailyUse;
  final List<String> keywords;
  final bool isCustom;

  bool matchesQuery(String rawQuery) {
    final q = normalizeSearchText(rawQuery);
    if (q.isEmpty) return true;
    if (normalizeSearchText(name).contains(q)) return true;
    if (normalizeSearchText(category.label).contains(q)) return true;
    for (final kw in keywords) {
      if (normalizeSearchText(kw).contains(q)) return true;
    }
    return false;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'emoji': emoji,
        'category': category.name,
        'defaultLocation': defaultLocation.name,
        'defaultUnit': defaultUnit.name,
        'defaultShelfLifeDays': defaultShelfLifeDays,
        'suggestedMinStock': suggestedMinStock,
        'suggestedBuyQuantity': suggestedBuyQuantity,
        'estimatedDailyUse': estimatedDailyUse,
        'keywords': keywords,
        'isCustom': isCustom,
      };

  factory CatalogProduct.fromJson(Map<String, dynamic> json) {
    final unit = MeasurementUnit.fromName(json['defaultUnit'] as String?);
    return CatalogProduct(
      id: json['id'] as String,
      name: json['name'] as String,
      emoji: (json['emoji'] as String?) ?? '🧺',
      category: ProductCategory.fromName(json['category'] as String?),
      defaultLocation: StorageLocation.fromName(json['defaultLocation'] as String?),
      defaultUnit: unit,
      defaultShelfLifeDays: (json['defaultShelfLifeDays'] as num?)?.toInt() ?? 14,
      suggestedMinStock: (json['suggestedMinStock'] as num?)?.toDouble() ?? unit.defaultMin,
      suggestedBuyQuantity: (json['suggestedBuyQuantity'] as num?)?.toDouble() ?? unit.defaultBuy,
      estimatedDailyUse: (json['estimatedDailyUse'] as num?)?.toDouble() ?? (unit.step * 0.25),
      keywords: (json['keywords'] as List<dynamic>?)?.cast<String>() ?? const [],
      isCustom: (json['isCustom'] as bool?) ?? true,
    );
  }
}
