import 'enums.dart';

/// Producto disponible actualmente en la alacena / nevera / congelador de casa.
class PantryItem {
  const PantryItem({
    required this.id,
    required this.catalogProductId,
    required this.name,
    required this.emoji,
    required this.category,
    required this.location,
    required this.unit,
    required this.quantity,
    required this.minStock,
    required this.dailyConsumptionRate,
    required this.updatedAt,
    this.autoRestock = true,
    this.expiryDate,
    this.lastConsumedAt,
    this.defaultShelfLifeDays = 14,
  });

  final String id;
  final String catalogProductId;
  final String name;
  final String emoji;
  final ProductCategory category;
  final StorageLocation location;
  final MeasurementUnit unit;
  final double quantity;
  final double minStock;

  /// Velocidad estimada de consumo diario (unidades/día), aprendida dinámicamente.
  final double dailyConsumptionRate;
  final DateTime updatedAt;
  final bool autoRestock;
  final DateTime? expiryDate;
  final DateTime? lastConsumedAt;
  final int defaultShelfLifeDays;

  bool get isLowStock => quantity <= minStock;
  bool get isOutOfStock => quantity <= 0.0001;

  PantryItem copyWith({
    String? id,
    String? catalogProductId,
    String? name,
    String? emoji,
    ProductCategory? category,
    StorageLocation? location,
    MeasurementUnit? unit,
    double? quantity,
    double? minStock,
    double? dailyConsumptionRate,
    DateTime? updatedAt,
    bool? autoRestock,
    DateTime? expiryDate,
    bool clearExpiryDate = false,
    DateTime? lastConsumedAt,
    int? defaultShelfLifeDays,
  }) {
    return PantryItem(
      id: id ?? this.id,
      catalogProductId: catalogProductId ?? this.catalogProductId,
      name: name ?? this.name,
      emoji: emoji ?? this.emoji,
      category: category ?? this.category,
      location: location ?? this.location,
      unit: unit ?? this.unit,
      quantity: quantity ?? this.quantity,
      minStock: minStock ?? this.minStock,
      dailyConsumptionRate: dailyConsumptionRate ?? this.dailyConsumptionRate,
      updatedAt: updatedAt ?? this.updatedAt,
      autoRestock: autoRestock ?? this.autoRestock,
      expiryDate: clearExpiryDate ? null : (expiryDate ?? this.expiryDate),
      lastConsumedAt: lastConsumedAt ?? this.lastConsumedAt,
      defaultShelfLifeDays: defaultShelfLifeDays ?? this.defaultShelfLifeDays,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'catalogProductId': catalogProductId,
        'name': name,
        'emoji': emoji,
        'category': category.name,
        'location': location.name,
        'unit': unit.name,
        'quantity': quantity,
        'minStock': minStock,
        'dailyConsumptionRate': dailyConsumptionRate,
        'updatedAt': updatedAt.toIso8601String(),
        'autoRestock': autoRestock,
        'expiryDate': expiryDate?.toIso8601String(),
        'lastConsumedAt': lastConsumedAt?.toIso8601String(),
        'defaultShelfLifeDays': defaultShelfLifeDays,
      };

  factory PantryItem.fromJson(Map<String, dynamic> json) {
    final unit = MeasurementUnit.fromName(json['unit'] as String?);
    return PantryItem(
      id: json['id'] as String,
      catalogProductId: json['catalogProductId'] as String,
      name: json['name'] as String,
      emoji: (json['emoji'] as String?) ?? '🧺',
      category: ProductCategory.fromName(json['category'] as String?),
      location: StorageLocation.fromName(json['location'] as String?),
      unit: unit,
      quantity: (json['quantity'] as num).toDouble(),
      minStock: (json['minStock'] as num?)?.toDouble() ?? unit.defaultMin,
      dailyConsumptionRate:
          (json['dailyConsumptionRate'] as num?)?.toDouble() ?? (unit.step * 0.25),
      updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ?? DateTime.now(),
      autoRestock: (json['autoRestock'] as bool?) ?? true,
      expiryDate: json['expiryDate'] != null
          ? DateTime.tryParse(json['expiryDate'] as String)
          : null,
      lastConsumedAt: json['lastConsumedAt'] != null
          ? DateTime.tryParse(json['lastConsumedAt'] as String)
          : null,
      defaultShelfLifeDays: (json['defaultShelfLifeDays'] as num?)?.toInt() ?? 14,
    );
  }
}
