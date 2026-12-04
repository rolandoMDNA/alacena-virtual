import 'enums.dart';

/// Artículo pendiente o en el carrito dentro de la lista de la compra.
class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.catalogProductId,
    required this.name,
    required this.emoji,
    required this.category,
    required this.targetLocation,
    required this.defaultShelfLifeDays,
    required this.unit,
    required this.quantity,
    required this.addedAt,
    this.isChecked = false,
    this.isAutoAdded = false,
    this.reason,
  });

  final String id;
  final String catalogProductId;
  final String name;
  final String emoji;
  final ProductCategory category;
  final StorageLocation targetLocation;
  final int defaultShelfLifeDays;
  final MeasurementUnit unit;
  final double quantity;
  final DateTime addedAt;

  /// Marcado como metido en el carro físico en el supermercado.
  final bool isChecked;

  /// Añadido automáticamente por el algoritmo de stock mínimo o sugeridor de recetas.
  final bool isAutoAdded;

  /// Explicación breve para el usuario (ej. "Stock bajo en casa", "Para Tortilla de patatas").
  final String? reason;

  ShoppingItem copyWith({
    String? id,
    String? catalogProductId,
    String? name,
    String? emoji,
    ProductCategory? category,
    StorageLocation? targetLocation,
    int? defaultShelfLifeDays,
    MeasurementUnit? unit,
    double? quantity,
    DateTime? addedAt,
    bool? isChecked,
    bool? isAutoAdded,
    String? reason,
    bool clearReason = false,
  }) {
    return ShoppingItem(
      id: id ?? this.id,
      catalogProductId: catalogProductId ?? this.catalogProductId,
      name: name ?? this.name,
      emoji: emoji ?? this.emoji,
      category: category ?? this.category,
      targetLocation: targetLocation ?? this.targetLocation,
      defaultShelfLifeDays: defaultShelfLifeDays ?? this.defaultShelfLifeDays,
      unit: unit ?? this.unit,
      quantity: quantity ?? this.quantity,
      addedAt: addedAt ?? this.addedAt,
      isChecked: isChecked ?? this.isChecked,
      isAutoAdded: isAutoAdded ?? this.isAutoAdded,
      reason: clearReason ? null : (reason ?? this.reason),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'catalogProductId': catalogProductId,
        'name': name,
        'emoji': emoji,
        'category': category.name,
        'targetLocation': targetLocation.name,
        'defaultShelfLifeDays': defaultShelfLifeDays,
        'unit': unit.name,
        'quantity': quantity,
        'addedAt': addedAt.toIso8601String(),
        'isChecked': isChecked,
        'isAutoAdded': isAutoAdded,
        'reason': reason,
      };

  factory ShoppingItem.fromJson(Map<String, dynamic> json) {
    return ShoppingItem(
      id: json['id'] as String,
      catalogProductId: json['catalogProductId'] as String,
      name: json['name'] as String,
      emoji: (json['emoji'] as String?) ?? '🛒',
      category: ProductCategory.fromName(json['category'] as String?),
      targetLocation: StorageLocation.fromName(json['targetLocation'] as String?),
      defaultShelfLifeDays: (json['defaultShelfLifeDays'] as num?)?.toInt() ?? 14,
      unit: MeasurementUnit.fromName(json['unit'] as String?),
      quantity: (json['quantity'] as num).toDouble(),
      addedAt: DateTime.tryParse((json['addedAt'] as String?) ?? '') ?? DateTime.now(),
      isChecked: (json['isChecked'] as bool?) ?? false,
      isAutoAdded: (json['isAutoAdded'] as bool?) ?? false,
      reason: json['reason'] as String?,
    );
  }
}
