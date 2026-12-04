import 'package:material_ui/material_ui.dart';

/// Categorías de productos organizadas también por el recorrido óptimo de pasillos
/// en el Modo Supermercado (primero frescos resistentes y secos, al final refrigerados
/// y congelados para no romper la cadena de frío).
enum ProductCategory {
  fruitsAndVeg(
    label: 'Frutas y Verduras',
    shortLabel: 'Fruta/Verdura',
    emoji: '🥬',
    aisleOrder: 1,
    aisleHint: 'Pasillo 1 · Frescos de entrada',
    color: Color(0xFF2E7D32),
  ),
  bakeryAndBreakfast(
    label: 'Panadería y Desayuno',
    shortLabel: 'Pan/Desayuno',
    emoji: '🥖',
    aisleOrder: 2,
    aisleHint: 'Pasillo 2 · Horno, cereales y café',
    color: Color(0xFFB26A00),
  ),
  grainsAndPasta(
    label: 'Arroz, Pasta y Harinas',
    shortLabel: 'Pasta/Arroz',
    emoji: '🍝',
    aisleOrder: 3,
    aisleHint: 'Pasillo 3 · Básicos secos',
    color: Color(0xFFC68400),
  ),
  legumesAndCanned(
    label: 'Legumbres y Conservas',
    shortLabel: 'Conservas',
    emoji: '🥫',
    aisleOrder: 4,
    aisleHint: 'Pasillo 4 · Latas y botes',
    color: Color(0xFF8D4E2A),
  ),
  oilsSaucesSpices(
    label: 'Aceites, Salsas y Especias',
    shortLabel: 'Aceite/Salsas',
    emoji: '🫒',
    aisleOrder: 5,
    aisleHint: 'Pasillo 5 · Condimentos',
    color: Color(0xFF558B2F),
  ),
  drinksAndBroths(
    label: 'Bebidas y Caldos',
    shortLabel: 'Bebidas',
    emoji: '🧃',
    aisleOrder: 6,
    aisleHint: 'Pasillo 6 · Líquidos y bricks',
    color: Color(0xFF0277BD),
  ),
  meatAndPoultry(
    label: 'Carnes y Embutidos',
    shortLabel: 'Carnes',
    emoji: '🍗',
    aisleOrder: 7,
    aisleHint: 'Pasillo 7 · Carnicería y charcutería (frío)',
    color: Color(0xFFC62828),
  ),
  fishAndSeafood(
    label: 'Pescados y Mariscos',
    shortLabel: 'Pescados',
    emoji: '🐟',
    aisleOrder: 8,
    aisleHint: 'Pasillo 8 · Pescadería (frío)',
    color: Color(0xFF00838F),
  ),
  dairyAndEggs(
    label: 'Lácteos y Huevos',
    shortLabel: 'Lácteos',
    emoji: '🥛',
    aisleOrder: 9,
    aisleHint: 'Pasillo 9 · Refrigerados',
    color: Color(0xFF1565C0),
  ),
  frozen(
    label: 'Congelados',
    shortLabel: 'Congelados',
    emoji: '🧊',
    aisleOrder: 10,
    aisleHint: 'Pasillo 10 · Final del recorrido (cadena de frío)',
    color: Color(0xFF283593),
  ),
  other(
    label: 'Otros Básicos',
    shortLabel: 'Otros',
    emoji: '🧺',
    aisleOrder: 11,
    aisleHint: 'Pasillo general',
    color: Color(0xFF546E7A),
  );

  const ProductCategory({
    required this.label,
    required this.shortLabel,
    required this.emoji,
    required this.aisleOrder,
    required this.aisleHint,
    required this.color,
  });

  final String label;
  final String shortLabel;
  final String emoji;
  final int aisleOrder;
  final String aisleHint;
  final Color color;

  static ProductCategory fromName(String? value) {
    return ProductCategory.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ProductCategory.other,
    );
  }
}

/// Ubicación física dentro del hogar.
enum StorageLocation {
  nevera(label: 'Nevera', emoji: '❄️', icon: Icons.kitchen_rounded),
  despensa(label: 'Despensa', emoji: '🧺', icon: Icons.inventory_2_outlined),
  congelador(label: 'Congelador', emoji: '🧊', icon: Icons.ac_unit_rounded);

  const StorageLocation({
    required this.label,
    required this.emoji,
    required this.icon,
  });

  final String label;
  final String emoji;
  final IconData icon;

  static StorageLocation fromName(String? value) {
    return StorageLocation.values.firstWhere(
      (e) => e.name == value,
      orElse: () => StorageLocation.despensa,
    );
  }
}

/// Unidades de medida con incrementos inteligentes para ajustar con un solo toque.
enum MeasurementUnit {
  ud(label: 'ud', fullName: 'Unidades', step: 1, defaultMin: 2, defaultBuy: 4),
  kg(label: 'kg', fullName: 'Kilogramos', step: 0.25, defaultMin: 0.5, defaultBuy: 1),
  g(label: 'g', fullName: 'Gramos', step: 100, defaultMin: 200, defaultBuy: 500),
  l(label: 'L', fullName: 'Litros', step: 0.5, defaultMin: 1, defaultBuy: 2),
  ml(label: 'ml', fullName: 'Mililitros', step: 100, defaultMin: 200, defaultBuy: 500),
  pack(label: 'paq.', fullName: 'Paquete', step: 1, defaultMin: 1, defaultBuy: 2),
  can(label: 'lata', fullName: 'Lata', step: 1, defaultMin: 1, defaultBuy: 3),
  jar(label: 'bote', fullName: 'Bote', step: 1, defaultMin: 1, defaultBuy: 1),
  dozen(label: 'docena', fullName: 'Docena', step: 0.5, defaultMin: 0.5, defaultBuy: 1);

  const MeasurementUnit({
    required this.label,
    required this.fullName,
    required this.step,
    required this.defaultMin,
    required this.defaultBuy,
  });

  final String label;
  final String fullName;
  final double step;
  final double defaultMin;
  final double defaultBuy;

  static MeasurementUnit fromName(String? value) {
    return MeasurementUnit.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MeasurementUnit.ud,
    );
  }
}

/// Estado de frescura / caducidad calculado por el motor inteligente.
enum ExpiryStatus {
  expired,
  urgent,
  soon,
  fresh,
  noDate,
}
