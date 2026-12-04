import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:alacena_virtual/data/preloaded_catalog.dart';
import 'package:alacena_virtual/data/preloaded_recipes.dart';
import 'package:alacena_virtual/data/storage_repository.dart';
import 'package:alacena_virtual/main.dart';
import 'package:alacena_virtual/models/enums.dart';
import 'package:alacena_virtual/models/pantry_item.dart';
import 'package:alacena_virtual/models/shopping_item.dart';
import 'package:alacena_virtual/services/security_service.dart';
import 'package:alacena_virtual/services/smart_pantry_engine.dart';
import 'package:alacena_virtual/state/pantry_controller.dart';

void main() {
  group('SmartPantryEngine - Algoritmos Inteligentes', () {
    const engine = SmartPantryEngine();
    final refDate = DateTime(2026, 12, 4, 12);

    test('1. Auto-reposición añade a la compra al bajar del mínimo y limpia al reponer', () {
      final milk = PantryItem(
        id: 'p1',
        catalogProductId: 'dai_leche',
        name: 'Leche',
        emoji: '🥛',
        category: ProductCategory.dairyAndEggs,
        location: StorageLocation.despensa,
        unit: MeasurementUnit.l,
        quantity: 1.0,
        minStock: 2.0,
        dailyConsumptionRate: 0.5,
        updatedAt: refDate,
      );

      final afterDrop = engine.syncAutoRestockForItem(
        item: milk,
        currentShopping: const [],
        now: refDate,
      );
      expect(afterDrop.length, 1);
      expect(afterDrop.first.catalogProductId, 'dai_leche');
      expect(afterDrop.first.isAutoAdded, isTrue);
      expect(afterDrop.first.quantity, greaterThanOrEqualTo(3.0));

      final restockedMilk = milk.copyWith(quantity: 6.0);
      final afterRestock = engine.syncAutoRestockForItem(
        item: restockedMilk,
        currentShopping: afterDrop,
        now: refDate,
      );
      expect(afterRestock, isEmpty);
    });

    test('2. Detecta caducidad urgente y riesgo de desperdicio según ritmo de consumo', () {
      final yogurtWithWasteRisk = PantryItem(
        id: 'p2',
        catalogProductId: 'dai_yogur',
        name: 'Yogur natural',
        emoji: '🥣',
        category: ProductCategory.dairyAndEggs,
        location: StorageLocation.nevera,
        unit: MeasurementUnit.ud,
        quantity: 8,
        minStock: 2,
        dailyConsumptionRate: 0.5,
        expiryDate: DateTime(2026, 12, 8),
        updatedAt: refDate,
      );

      final health = engine.analyzeItemHealth(
        yogurtWithWasteRisk,
        referenceDate: refDate,
      );
      expect(health.expiryStatus, ExpiryStatus.soon);
      expect(health.daysUntilExpiry, 4);
      expect(health.estimatedDaysUntilEmpty, closeTo(16.0, 0.01));
      expect(health.hasWasteRisk, isTrue);
    });

    test('3. Modo Supermercado ordena congelados al final y vuelca el carrito con FEFO', () {
      final frozenItem = ShoppingItem(
        id: 's1',
        catalogProductId: 'fro_guisantes',
        name: 'Guisantes congelados',
        emoji: '🫛',
        category: ProductCategory.frozen,
        targetLocation: StorageLocation.congelador,
        defaultShelfLifeDays: 180,
        unit: MeasurementUnit.g,
        quantity: 500,
        addedAt: refDate,
        isChecked: true,
      );
      final freshVeg = ShoppingItem(
        id: 's2',
        catalogProductId: 'veg_tomate',
        name: 'Tomates',
        emoji: '🍅',
        category: ProductCategory.fruitsAndVeg,
        targetLocation: StorageLocation.nevera,
        defaultShelfLifeDays: 6,
        unit: MeasurementUnit.ud,
        quantity: 6,
        addedAt: refDate,
        isChecked: false,
      );

      final groups = engine.groupShoppingBySupermarketRoute([frozenItem, freshVeg]);
      expect(groups.first.category, ProductCategory.fruitsAndVeg);
      expect(groups.last.category, ProductCategory.frozen);

      final checkout = engine.checkoutCartToPantry(
        currentPantry: const [],
        currentShopping: [frozenItem, freshVeg],
        catalogById: {for (final c in kPreloadedCatalog) c.id: c},
        now: refDate,
      );
      expect(checkout.movedCount, 1);
      expect(checkout.remainingShopping.length, 1);
      expect(checkout.updatedPantry.first.catalogProductId, 'fro_guisantes');
      expect(checkout.updatedPantry.first.location, StorageLocation.congelador);
    });

    test('4. Sugeridor de recetas prioriza platos con todos los ingredientes y caducidades', () {
      final demo = createDemoStarterSnapshot(now: refDate);
      final recs = engine.rankRecipesForPantry(
        recipes: kPreloadedRecipes,
        pantryItems: demo.pantryItems,
        referenceDate: refDate,
      );

      expect(recs, isNotEmpty);
      final topReady = recs.first;
      expect(topReady.canCookNow, isTrue);
      expect(topReady.recipe.id, 'rec_revuelto_espinacas_champi');
      expect(topReady.expiringIngredientsNames, isNotEmpty);
    });

    test('5. SecurityService sanitiza entradas y calcula hash SHA-256 determinista', () {
      const security = SecurityService();
      expect(
        security.sanitizeUserText('  Leche\u0000  fresca\n '),
        'Leche fresca',
      );
      final h1 = security.computeIntegrityHash('{"ok":true}');
      final h2 = security.computeIntegrityHash('{"ok":true}');
      expect(h1, equals(h2));
      expect(h1.length, 64);
    });
  });

  testWidgets('Arranca con tutorial, alacena vacía, catálogo disponible y tema Azul Profundo',
      (WidgetTester tester) async {
    final controller = PantryController(
      storage: InMemoryStorageRepository(),
      securityService: const SecurityService(enableNativeChannel: false),
    );
    await controller.initialize();

    expect(controller.pantryItems, isEmpty);
    expect(controller.shoppingItems, isEmpty);
    expect(controller.fullCatalog.length, greaterThan(60));
    expect(controller.hasCompletedOnboarding, isFalse);

    await tester.pumpWidget(AlacenaVirtualApp(controller: controller));
    await tester.pumpAndSettle();

    // Verifica que aparece el tutorial de inicio
    expect(find.text('Controla tu comida sin esfuerzo'), findsOneWidget);
    expect(find.text('Azul profundo'), findsOneWidget);

    // Activar tema oscuro Azul profundo desde el tutorial
    await tester.ensureVisible(find.text('Azul profundo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Azul profundo'));
    await tester.pumpAndSettle();
    expect(controller.themePreference, AppThemePreference.deepBlue);
    expect(controller.themeMode, ThemeMode.dark);

    // Completar / saltar tutorial para entrar a la app principal
    await tester.tap(find.text('Saltar tutorial'));
    await tester.pumpAndSettle();

    expect(controller.hasCompletedOnboarding, isTrue);
    expect(find.text('Tu alacena empieza limpia'), findsOneWidget);

    // Abrir catálogo precargado y añadir Tomates a la alacena
    await tester.tap(find.text('Explorar catálogo precargado'));
    await tester.pumpAndSettle();
    expect(find.text('Tomates'), findsOneWidget);
    await tester.tap(find.text('6 ud').first);
    await tester.pumpAndSettle();
    expect(controller.findPantryByCatalogId('veg_tomate'), isNotNull);
  });
}
