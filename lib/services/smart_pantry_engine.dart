import 'dart:math' as math;

import '../models/catalog_product.dart';
import '../models/enums.dart';
import '../models/pantry_item.dart';
import '../models/recipe.dart';
import '../models/shopping_item.dart';
import '../utils/text_normalizer.dart';

/// Diagnóstico inteligente de salud, caducidad y predicción de agotamiento para un producto.
class ItemHealthAnalysis {
  const ItemHealthAnalysis({
    required this.item,
    required this.expiryStatus,
    required this.daysUntilExpiry,
    required this.estimatedDaysUntilEmpty,
    required this.hasWasteRisk,
    required this.urgencyScore,
    required this.summaryLabel,
  });

  final PantryItem item;
  final ExpiryStatus expiryStatus;
  final int? daysUntilExpiry;
  final double? estimatedDaysUntilEmpty;

  /// Verdadero cuando al ritmo actual de consumo el producto caducará antes de terminarse.
  final bool hasWasteRisk;

  /// Puntuación de prioridad (0..100) para ordenar alertas en el panel de control.
  final double urgencyScore;
  final String summaryLabel;
}

/// Alerta o recomendación accionable generada por el motor inteligente.
enum InsightType {
  expired,
  expiringSoon,
  wasteRisk,
  predictedRunOut,
  lowStock,
}

class SmartInsight {
  const SmartInsight({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.priority,
    this.pantryItemId,
    this.catalogProductId,
  });

  final InsightType type;
  final String title;
  final String subtitle;
  final String emoji;
  final double priority;
  final String? pantryItemId;
  final String? catalogProductId;
}

/// Detalle de evaluación de un ingrediente dentro de una receta sugerida.
class IngredientMatchStatus {
  const IngredientMatchStatus({
    required this.ingredient,
    required this.availableQuantity,
    required this.missingQuantity,
    required this.isSatisfied,
    required this.isExpiringSoon,
  });

  final RecipeIngredient ingredient;
  final double availableQuantity;
  final double missingQuantity;
  final bool isSatisfied;
  final bool isExpiringSoon;
}

/// Resultado puntuado del algoritmo "¿Qué cocino hoy?".
class RecipeRecommendation {
  const RecipeRecommendation({
    required this.recipe,
    required this.score,
    required this.canCookNow,
    required this.ingredientStatuses,
    required this.expiringIngredientsNames,
    required this.missingRequiredCount,
  });

  final Recipe recipe;
  final double score;
  final bool canCookNow;
  final List<IngredientMatchStatus> ingredientStatuses;
  final List<String> expiringIngredientsNames;
  final int missingRequiredCount;
}

/// Grupo de pasillo ordenado para el Modo Supermercado.
class SupermarketAisleGroup {
  const SupermarketAisleGroup({
    required this.category,
    required this.items,
  });

  final ProductCategory category;
  final List<ShoppingItem> items;

  int get checkedCount => items.where((i) => i.isChecked).length;
}

/// Resultado de volcar el carrito del supermercado a la alacena.
class CheckoutResult {
  const CheckoutResult({
    required this.updatedPantry,
    required this.remainingShopping,
    required this.movedCount,
  });

  final List<PantryItem> updatedPantry;
  final List<ShoppingItem> remainingShopping;
  final int movedCount;
}

/// Motor central de algoritmos inteligentes de Alacena Virtual.
class SmartPantryEngine {
  const SmartPantryEngine();

  /// Factor de aprendizaje para la Media Móvil Exponencial (EMA) del ritmo de consumo.
  static const double _emaAlpha = 0.35;

  // ───────────────────────────────────────────────────────────────────────────
  // ALGORITMO 1: PREDICCIÓN DE CONSUMO ADAPTATIVO (EMA) Y CONTROL DE CADUCIDAD
  // ───────────────────────────────────────────────────────────────────────────

  /// Actualiza la tasa de consumo diario aprendiendo del uso real del usuario.
  double calculateUpdatedConsumptionRate({
    required PantryItem item,
    required double consumedAmount,
    required DateTime now,
  }) {
    if (consumedAmount <= 0) return item.dailyConsumptionRate;

    final referenceTime = item.lastConsumedAt ?? item.updatedAt;
    final elapsedHours = now.difference(referenceTime).inHours;
    // Evita picos irreales cuando se hacen varios toques seguidos el mismo día.
    final effectiveDays = math.max(1.0, elapsedHours / 24.0);
    final observedDailyRate = consumedAmount / effectiveDays;

    final minPlausible = item.unit.step * 0.02;
    final maxPlausible = item.unit.defaultBuy * 2.0;
    final clampedObserved = observedDailyRate.clamp(minPlausible, maxPlausible);

    if (item.dailyConsumptionRate <= 0) {
      return clampedObserved;
    }
    return (_emaAlpha * clampedObserved) + ((1 - _emaAlpha) * item.dailyConsumptionRate);
  }

  /// Analiza la frescura, días restantes de stock y riesgo de desperdicio de un producto.
  ItemHealthAnalysis analyzeItemHealth(PantryItem item, {DateTime? referenceDate}) {
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    int? daysUntilExpiry;
    var expiryStatus = ExpiryStatus.noDate;

    if (item.expiryDate != null) {
      final expDay = DateTime(
        item.expiryDate!.year,
        item.expiryDate!.month,
        item.expiryDate!.day,
      );
      daysUntilExpiry = expDay.difference(today).inDays;
      if (daysUntilExpiry < 0) {
        expiryStatus = ExpiryStatus.expired;
      } else if (daysUntilExpiry <= 2) {
        expiryStatus = ExpiryStatus.urgent;
      } else if (daysUntilExpiry <= 5) {
        expiryStatus = ExpiryStatus.soon;
      } else {
        expiryStatus = ExpiryStatus.fresh;
      }
    }

    double? estimatedDaysUntilEmpty;
    if (item.quantity > 0 && item.dailyConsumptionRate > 0.001) {
      estimatedDaysUntilEmpty = item.quantity / item.dailyConsumptionRate;
    }

    // Riesgo de desperdicio: caduca pronto (<= 6 días) pero al ritmo actual tardarías más en gastarlo.
    final hasWasteRisk = item.quantity > 0 &&
        daysUntilExpiry != null &&
        daysUntilExpiry >= 0 &&
        daysUntilExpiry <= 6 &&
        estimatedDaysUntilEmpty != null &&
        estimatedDaysUntilEmpty > (daysUntilExpiry + 1.2);

    double urgency = 0;
    String summary;

    if (item.isOutOfStock) {
      urgency = 82;
      summary = 'Agotado en casa';
    } else if (expiryStatus == ExpiryStatus.expired) {
      urgency = 100;
      final ago = daysUntilExpiry!.abs();
      summary = ago == 1 ? 'Caducó ayer' : 'Caducado hace $ago días';
    } else if (expiryStatus == ExpiryStatus.urgent) {
      urgency = 94 - (daysUntilExpiry! * 3);
      summary = daysUntilExpiry == 0
          ? 'Caduca hoy · ¡Úsalo ya!'
          : (daysUntilExpiry == 1 ? 'Caduca mañana' : 'Caduca en 2 días');
    } else if (hasWasteRisk) {
      urgency = 80;
      summary =
          'Caduca en $daysUntilExpiry d, pero tienes para ~${estimatedDaysUntilEmpty.ceil()} d';
    } else if (expiryStatus == ExpiryStatus.soon) {
      urgency = (72 - daysUntilExpiry!).toDouble();
      summary = 'Caduca en $daysUntilExpiry días';
    } else if (item.isLowStock) {
      urgency = 62;
      summary =
          'Stock bajo (mín. ${formatQuantity(item.minStock)} ${item.unit.label})';
    } else if (estimatedDaysUntilEmpty != null && estimatedDaysUntilEmpty <= 3.0) {
      urgency = 55;
      summary = 'Se agotará en ~${estimatedDaysUntilEmpty.ceil()} días a tu ritmo';
    } else if (daysUntilExpiry != null) {
      urgency = math.max(5.0, 35.0 - daysUntilExpiry);
      summary = 'Fresco · $daysUntilExpiry d restantes';
    } else if (estimatedDaysUntilEmpty != null && estimatedDaysUntilEmpty <= 14) {
      urgency = 15;
      summary = 'Dura ~${estimatedDaysUntilEmpty.round()} días a tu ritmo';
    } else {
      urgency = 5;
      summary = 'Stock óptimo';
    }

    return ItemHealthAnalysis(
      item: item,
      expiryStatus: expiryStatus,
      daysUntilExpiry: daysUntilExpiry,
      estimatedDaysUntilEmpty: estimatedDaysUntilEmpty,
      hasWasteRisk: hasWasteRisk,
      urgencyScore: urgency,
      summaryLabel: summary,
    );
  }

  /// Genera la lista priorizada de alertas e insights inteligentes para el hogar.
  List<SmartInsight> generateInsights(
    List<PantryItem> pantryItems, {
    DateTime? referenceDate,
  }) {
    final insights = <SmartInsight>[];
    for (final item in pantryItems) {
      final health = analyzeItemHealth(item, referenceDate: referenceDate);

      if (item.quantity > 0 && health.expiryStatus == ExpiryStatus.expired) {
        insights.add(
          SmartInsight(
            type: InsightType.expired,
            title: '${item.name} ha caducado',
            subtitle:
                '${health.summaryLabel} (${formatQuantity(item.quantity)} ${item.unit.label} en ${item.location.label})',
            emoji: item.emoji,
            priority: 100,
            pantryItemId: item.id,
            catalogProductId: item.catalogProductId,
          ),
        );
      } else if (item.quantity > 0 && health.expiryStatus == ExpiryStatus.urgent) {
        insights.add(
          SmartInsight(
            type: InsightType.expiringSoon,
            title: 'Prioriza consumir ${item.name}',
            subtitle:
                '${health.summaryLabel} · Tienes ${formatQuantity(item.quantity)} ${item.unit.label}',
            emoji: item.emoji,
            priority: 92,
            pantryItemId: item.id,
            catalogProductId: item.catalogProductId,
          ),
        );
      } else if (health.hasWasteRisk) {
        insights.add(
          SmartInsight(
            type: InsightType.wasteRisk,
            title: 'Riesgo de desperdicio en ${item.name}',
            subtitle: health.summaryLabel,
            emoji: item.emoji,
            priority: 82,
            pantryItemId: item.id,
            catalogProductId: item.catalogProductId,
          ),
        );
      } else if (!item.isLowStock &&
          health.estimatedDaysUntilEmpty != null &&
          health.estimatedDaysUntilEmpty! <= 2.5) {
        insights.add(
          SmartInsight(
            type: InsightType.predictedRunOut,
            title: '${item.name} se acabará pronto',
            subtitle:
                'Quedan ${formatQuantity(item.quantity)} ${item.unit.label} (~${health.estimatedDaysUntilEmpty!.ceil()} días según tu consumo)',
            emoji: item.emoji,
            priority: 65,
            pantryItemId: item.id,
            catalogProductId: item.catalogProductId,
          ),
        );
      } else if (item.isLowStock && item.minStock > 0) {
        insights.add(
          SmartInsight(
            type: InsightType.lowStock,
            title: item.isOutOfStock
                ? '${item.name} agotado'
                : 'Queda poco ${item.name}',
            subtitle: item.autoRestock
                ? 'Añadido automáticamente a la lista de la compra'
                : 'Quedan ${formatQuantity(item.quantity)} ${item.unit.label}',
            emoji: item.emoji,
            priority: 58,
            pantryItemId: item.id,
            catalogProductId: item.catalogProductId,
          ),
        );
      }
    }

    insights.sort((a, b) => b.priority.compareTo(a.priority));
    return insights;
  }

  // ───────────────────────────────────────────────────────────────────────────
  // ALGORITMO 2: AUTO-LISTA DE LA COMPRA POR UMBRAL DE STOCK MÍNIMO
  // ───────────────────────────────────────────────────────────────────────────

  /// Sincroniza un producto de la alacena con la lista de la compra:
  /// - Si `autoRestock` está activo y `quantity <= minStock`, calcula la cantidad óptima
  ///   de reposición y la añade o actualiza en la lista de la compra sin duplicar.
  /// - Si el usuario repone stock en casa por encima del mínimo y había un artículo
  ///   auto-añadido aún sin marcar, lo retira automáticamente para no comprar de más.
  List<ShoppingItem> syncAutoRestockForItem({
    required PantryItem item,
    required List<ShoppingItem> currentShopping,
    CatalogProduct? catalogEntry,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    final updated = List<ShoppingItem>.from(currentShopping);
    final existingIdx = updated.indexWhere(
      (s) => s.catalogProductId == item.catalogProductId && !s.isChecked,
    );

    if (item.autoRestock && item.minStock > 0 && item.quantity <= item.minStock) {
      // Cantidad objetivo: cubrir al menos el doble del mínimo o la compra habitual del catálogo.
      final catalogSuggested = catalogEntry?.suggestedBuyQuantity ?? item.unit.defaultBuy;
      final targetHomeStock = math.max(item.minStock * 2, catalogSuggested);
      final rawNeeded = math.max(item.unit.step, targetHomeStock - item.quantity);
      final roundedBuyQty = _roundUpToStep(rawNeeded, item.unit.step);
      final reasonText = item.isOutOfStock
          ? 'Agotado en casa'
          : 'Stock bajo (${formatQuantity(item.quantity)}/${formatQuantity(item.minStock)} ${item.unit.label})';

      if (existingIdx >= 0) {
        final existing = updated[existingIdx];
        if (existing.isAutoAdded) {
          updated[existingIdx] = existing.copyWith(
            quantity: math.max(existing.quantity, roundedBuyQty),
            reason: reasonText,
          );
        }
      } else {
        updated.insert(
          0,
          ShoppingItem(
            id: 'shop_${item.catalogProductId}_${timestamp.microsecondsSinceEpoch}',
            catalogProductId: item.catalogProductId,
            name: item.name,
            emoji: item.emoji,
            category: item.category,
            targetLocation: item.location,
            defaultShelfLifeDays:
                catalogEntry?.defaultShelfLifeDays ?? item.defaultShelfLifeDays,
            unit: item.unit,
            quantity: roundedBuyQty,
            addedAt: timestamp,
            isAutoAdded: true,
            reason: reasonText,
          ),
        );
      }
    } else if (item.quantity > item.minStock && existingIdx >= 0) {
      // Si ya tenemos suficiente en casa y fue añadido automáticamente, limpiamos la alerta.
      if (updated[existingIdx].isAutoAdded) {
        updated.removeAt(existingIdx);
      }
    }

    return updated;
  }

  // ───────────────────────────────────────────────────────────────────────────
  // ALGORITMO 3: MODO SUPERMERCADO INTELIGENTE (PASILLOS + VOLCADO FEFO)
  // ───────────────────────────────────────────────────────────────────────────

  /// Agrupa y ordena la lista siguiendo el circuito ideal del supermercado
  /// (dejando refrigerados y congelados para el final para proteger la cadena de frío).
  List<SupermarketAisleGroup> groupShoppingBySupermarketRoute(
    List<ShoppingItem> items, {
    bool hideChecked = false,
  }) {
    final filtered = hideChecked ? items.where((i) => !i.isChecked).toList() : items;
    final map = <ProductCategory, List<ShoppingItem>>{};

    for (final item in filtered) {
      map.putIfAbsent(item.category, () => []).add(item);
    }

    final categories = map.keys.toList()
      ..sort((a, b) => a.aisleOrder.compareTo(b.aisleOrder));

    return categories.map((category) {
      final groupItems = List<ShoppingItem>.from(map[category]!)
        ..sort((a, b) {
          if (a.isChecked != b.isChecked) {
            return a.isChecked ? 1 : -1;
          }
          return a.name.compareTo(b.name);
        });
      return SupermarketAisleGroup(category: category, items: groupItems);
    }).toList();
  }

  /// Pasa todos los productos marcados en el carro del supermercado directamente a la alacena:
  /// - Suma las cantidades compradas al inventario existente (o crea el registro en su ubicación ideal).
  /// - Aplica criterio FEFO (First Expired, First Out) para la fecha de caducidad: si el producto
  ///   estaba agotado (o caducado), asigna la nueva fecha fresca (`hoy + vidaÚtil`); si aún quedaba
  ///   stock válido con vencimiento anterior, conserva la fecha más próxima para no olvidar consumirlo.
  CheckoutResult checkoutCartToPantry({
    required List<PantryItem> currentPantry,
    required List<ShoppingItem> currentShopping,
    required Map<String, CatalogProduct> catalogById,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    final today = DateTime(timestamp.year, timestamp.month, timestamp.day);
    final checkedItems = currentShopping.where((i) => i.isChecked).toList();

    if (checkedItems.isEmpty) {
      return CheckoutResult(
        updatedPantry: currentPantry,
        remainingShopping: currentShopping,
        movedCount: 0,
      );
    }

    final updatedPantry = List<PantryItem>.from(currentPantry);

    for (final bought in checkedItems) {
      final catalogEntry = catalogById[bought.catalogProductId];
      final shelfLife = catalogEntry?.defaultShelfLifeDays ?? bought.defaultShelfLifeDays;
      final freshExpiry = today.add(Duration(days: shelfLife));

      final idx = updatedPantry.indexWhere(
        (p) => p.catalogProductId == bought.catalogProductId,
      );

      if (idx >= 0) {
        final existing = updatedPantry[idx];
        final hadValidRemainingStock = existing.quantity > 0.001 &&
            existing.expiryDate != null &&
            !existing.expiryDate!.isBefore(today);

        final effectiveExpiry = (hadValidRemainingStock &&
                existing.expiryDate!.isBefore(freshExpiry))
            ? existing.expiryDate
            : freshExpiry;

        updatedPantry[idx] = existing.copyWith(
          quantity: existing.quantity + bought.quantity,
          expiryDate: effectiveExpiry,
          updatedAt: timestamp,
        );
      } else {
        updatedPantry.insert(
          0,
          PantryItem(
            id: 'pan_${bought.catalogProductId}_${timestamp.microsecondsSinceEpoch}',
            catalogProductId: bought.catalogProductId,
            name: bought.name,
            emoji: bought.emoji,
            category: bought.category,
            location: catalogEntry?.defaultLocation ?? bought.targetLocation,
            unit: bought.unit,
            quantity: bought.quantity,
            minStock: catalogEntry?.suggestedMinStock ?? bought.unit.defaultMin,
            dailyConsumptionRate:
                catalogEntry?.estimatedDailyUse ?? (bought.unit.step * 0.25),
            updatedAt: timestamp,
            autoRestock: true,
            expiryDate: freshExpiry,
            defaultShelfLifeDays: shelfLife,
          ),
        );
      }
    }

    final remainingShopping = currentShopping.where((i) => !i.isChecked).toList();
    return CheckoutResult(
      updatedPantry: updatedPantry,
      remainingShopping: remainingShopping,
      movedCount: checkedItems.length,
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // ALGORITMO 4: SUGERIDOR "¿QUÉ COCINO HOY?" (AFINIDAD + ANTI-DESPERDICIO)
  // ───────────────────────────────────────────────────────────────────────────

  /// Evalúa y ordena las recetas puntuando disponibilidad de ingredientes en casa
  /// y dando prioridad extra a los ingredientes próximos a caducar.
  List<RecipeRecommendation> rankRecipesForPantry({
    required List<Recipe> recipes,
    required List<PantryItem> pantryItems,
    DateTime? referenceDate,
  }) {
    final pantryByCatalog = <String, PantryItem>{};
    for (final item in pantryItems) {
      if (item.quantity > 0) {
        pantryByCatalog[item.catalogProductId] = item;
      }
    }

    final recommendations = <RecipeRecommendation>[];

    for (final recipe in recipes) {
      final statuses = <IngredientMatchStatus>[];
      final expiringUsed = <String>[];
      var requiredCount = 0;
      var availabilityAccumulator = 0.0;
      var missingRequired = 0;
      var antiWasteBonus = 0.0;

      for (final ing in recipe.ingredients) {
        final inHome = pantryByCatalog[ing.catalogProductId];
        final availableQty = _convertCompatibleQuantity(
          amount: inHome?.quantity ?? 0,
          from: inHome?.unit ?? ing.unit,
          to: ing.unit,
        );
        final missingQty = math.max(0.0, ing.quantity - availableQty);
        final isSatisfied = availableQty + 0.0001 >= ing.quantity;

        var isExpiringSoon = false;
        if (inHome != null && availableQty > 0) {
          final health = analyzeItemHealth(inHome, referenceDate: referenceDate);
          if (health.expiryStatus == ExpiryStatus.urgent) {
            isExpiringSoon = true;
            antiWasteBonus += 16;
          } else if (health.hasWasteRisk || health.expiryStatus == ExpiryStatus.soon) {
            isExpiringSoon = true;
            antiWasteBonus += 10;
          }
          if (isExpiringSoon && !expiringUsed.contains(inHome.name)) {
            expiringUsed.add(inHome.name);
          }
        }

        if (!ing.optional) {
          requiredCount++;
          if (isSatisfied) {
            availabilityAccumulator += 1.0;
          } else {
            missingRequired++;
            // Crédito parcial si tenemos parte de la cantidad necesaria.
            availabilityAccumulator += (availableQty / ing.quantity).clamp(0.0, 0.75);
          }
        } else if (isSatisfied) {
          // Ligero plus si también tenemos los ingredientes opcionales.
          antiWasteBonus += 2;
        }

        statuses.add(
          IngredientMatchStatus(
            ingredient: ing,
            availableQuantity: availableQty,
            missingQuantity: _roundUpToStep(missingQty, ing.unit.step * 0.5),
            isSatisfied: isSatisfied,
            isExpiringSoon: isExpiringSoon,
          ),
        );
      }

      final baseAvailabilityRatio =
          requiredCount == 0 ? 1.0 : (availabilityAccumulator / requiredCount);
      final availabilityScore = baseAvailabilityRatio * 70.0;
      final cappedWasteBonus = math.min(25.0, antiWasteBonus);
      final speedBonus = recipe.prepMinutes <= 15
          ? 5.0
          : (recipe.prepMinutes <= 25 ? 3.0 : 1.0);

      final totalScore = (availabilityScore + cappedWasteBonus + speedBonus).clamp(0.0, 100.0);

      recommendations.add(
        RecipeRecommendation(
          recipe: recipe,
          score: totalScore,
          canCookNow: missingRequired == 0,
          ingredientStatuses: statuses,
          expiringIngredientsNames: expiringUsed,
          missingRequiredCount: missingRequired,
        ),
      );
    }

    recommendations.sort((a, b) {
      if (a.canCookNow != b.canCookNow) {
        return a.canCookNow ? -1 : 1;
      }
      return b.score.compareTo(a.score);
    });

    return recommendations;
  }

  /// Conversión automática entre unidades compatibles (`kg` <-> `g`, `L` <-> `ml`, `docena` <-> `ud`).
  double convertUnitQuantity({
    required double amount,
    required MeasurementUnit from,
    required MeasurementUnit to,
  }) {
    return _convertCompatibleQuantity(amount: amount, from: from, to: to);
  }

  double _convertCompatibleQuantity({
    required double amount,
    required MeasurementUnit from,
    required MeasurementUnit to,
  }) {
    if (from == to) return amount;
    if (from == MeasurementUnit.kg && to == MeasurementUnit.g) return amount * 1000;
    if (from == MeasurementUnit.g && to == MeasurementUnit.kg) return amount / 1000;
    if (from == MeasurementUnit.l && to == MeasurementUnit.ml) return amount * 1000;
    if (from == MeasurementUnit.ml && to == MeasurementUnit.l) return amount / 1000;
    if (from == MeasurementUnit.dozen && to == MeasurementUnit.ud) return amount * 12;
    if (from == MeasurementUnit.ud && to == MeasurementUnit.dozen) return amount / 12;
    return amount;
  }

  double _roundUpToStep(double value, double step) {
    if (value <= 0) return 0;
    final effectiveStep = step <= 0 ? 1.0 : step;
    return (value / effectiveStep).ceil() * effectiveStep;
  }
}
