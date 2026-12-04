import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/preloaded_catalog.dart';
import '../data/preloaded_recipes.dart';
import '../data/storage_repository.dart';
import '../models/catalog_product.dart';
import '../models/enums.dart';
import '../models/pantry_item.dart';
import '../models/recipe.dart';
import '../models/shopping_item.dart';
import '../services/security_service.dart';
import '../services/smart_pantry_engine.dart';

class PantryController extends ChangeNotifier {
  PantryController({
    required PantryStorageRepository storage,
    SmartPantryEngine engine = const SmartPantryEngine(),
    SecurityService securityService = const SecurityService(),
  }) {
    _storage = storage;
    _engine = engine;
    _security = securityService;
  }

  late final PantryStorageRepository _storage;
  late final SmartPantryEngine _engine;
  late final SecurityService _security;

  bool _isLoaded = false;
  bool _hasCompletedOnboarding = false;
  AppThemePreference _themePreference = AppThemePreference.system;
  bool _screenProtectionEnabled = false;
  bool _supermarketMode = true;
  bool _hideCheckedInSupermarket = false;

  List<PantryItem> _pantryItems = [];
  List<ShoppingItem> _shoppingItems = [];
  List<CatalogProduct> _customCatalog = [];
  List<Recipe> _customRecipes = [];

  bool get isLoaded => _isLoaded;
  bool get hasCompletedOnboarding => _hasCompletedOnboarding;
  AppThemePreference get themePreference => _themePreference;
  bool get screenProtectionEnabled => _screenProtectionEnabled;
  bool get supermarketMode => _supermarketMode;
  bool get hideCheckedInSupermarket => _hideCheckedInSupermarket;
  SmartPantryEngine get engine => _engine;
  SecurityService get securityService => _security;

  ThemeMode get themeMode {
    switch (_themePreference) {
      case AppThemePreference.light:
        return ThemeMode.light;
      case AppThemePreference.deepBlue:
        return ThemeMode.dark;
      case AppThemePreference.system:
        return ThemeMode.system;
    }
  }

  List<PantryItem> get pantryItems => List.unmodifiable(_pantryItems);
  List<ShoppingItem> get shoppingItems => List.unmodifiable(_shoppingItems);
  List<CatalogProduct> get customCatalog => List.unmodifiable(_customCatalog);

  /// Catálogo unificado: productos personalizados del usuario + catálogo precargado.
  List<CatalogProduct> get fullCatalog => [..._customCatalog, ...kPreloadedCatalog];

  Map<String, CatalogProduct> get catalogById => {
        for (final c in fullCatalog) c.id: c,
      };

  List<Recipe> get allRecipes => [..._customRecipes, ...kPreloadedRecipes];

  int get pendingShoppingCount => _shoppingItems.where((i) => !i.isChecked).length;
  int get checkedShoppingCount => _shoppingItems.where((i) => i.isChecked).length;

  int get expiringSoonCount {
    var count = 0;
    for (final item in _pantryItems) {
      if (item.quantity <= 0) continue;
      final health = _engine.analyzeItemHealth(item);
      if (health.expiryStatus == ExpiryStatus.expired ||
          health.expiryStatus == ExpiryStatus.urgent ||
          health.expiryStatus == ExpiryStatus.soon) {
        count++;
      }
    }
    return count;
  }

  List<SmartInsight> get smartInsights => _engine.generateInsights(_pantryItems);

  List<RecipeRecommendation> get recipeRecommendations =>
      _engine.rankRecipesForPantry(recipes: allRecipes, pantryItems: _pantryItems);

  List<SupermarketAisleGroup> get shoppingAisleGroups =>
      _engine.groupShoppingBySupermarketRoute(
        _shoppingItems,
        hideChecked: _supermarketMode && _hideCheckedInSupermarket,
      );

  Future<void> initialize() async {
    final saved = await _storage.loadSnapshot();
    if (saved != null) {
      _pantryItems = List<PantryItem>.from(saved.pantryItems);
      _shoppingItems = List<ShoppingItem>.from(saved.shoppingItems);
      _customCatalog = List<CatalogProduct>.from(saved.customCatalog);
      _customRecipes = List<Recipe>.from(saved.customRecipes);
      _hasCompletedOnboarding = saved.hasCompletedOnboarding;
      _themePreference = saved.themePreference;
      _screenProtectionEnabled = saved.screenProtectionEnabled;
    } else {
      // Arranque limpio: el catálogo precargado está disponible pero la alacena empieza vacía.
      final initial = createEmptyInitialSnapshot();
      _pantryItems = [];
      _shoppingItems = [];
      _customCatalog = [];
      _customRecipes = [];
      _hasCompletedOnboarding = initial.hasCompletedOnboarding;
      _themePreference = initial.themePreference;
      _screenProtectionEnabled = initial.screenProtectionEnabled;
      await _persist();
    }

    await _security.setScreenProtection(_screenProtectionEnabled);
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    await _storage.saveSnapshot(
      PantrySnapshot(
        pantryItems: _pantryItems,
        shoppingItems: _shoppingItems,
        customCatalog: _customCatalog,
        customRecipes: _customRecipes,
        hasCompletedOnboarding: _hasCompletedOnboarding,
        themePreference: _themePreference,
        screenProtectionEnabled: _screenProtectionEnabled,
      ),
    );
  }

  // ── PREFERENCIAS, TUTORIAL Y SEGURIDAD ────────────────────────────────────

  Future<void> completeOnboarding() async {
    _hasCompletedOnboarding = true;
    notifyListeners();
    await _persist();
  }

  Future<void> reopenOnboarding() async {
    _hasCompletedOnboarding = false;
    notifyListeners();
    await _persist();
  }

  Future<void> setThemePreference(AppThemePreference preference) async {
    _themePreference = preference;
    notifyListeners();
    await _persist();
  }

  Future<void> toggleQuickTheme(Brightness currentBrightness) async {
    final next = currentBrightness == Brightness.dark
        ? AppThemePreference.light
        : AppThemePreference.deepBlue;
    await setThemePreference(next);
  }

  Future<void> setScreenProtectionEnabled(bool enabled) async {
    _screenProtectionEnabled = enabled;
    await _security.setScreenProtection(enabled);
    notifyListeners();
    await _persist();
  }

  void setSupermarketMode(bool enabled) {
    _supermarketMode = enabled;
    notifyListeners();
  }

  void setHideCheckedInSupermarket(bool hide) {
    _hideCheckedInSupermarket = hide;
    notifyListeners();
  }

  PantryItem? findPantryByCatalogId(String catalogId) {
    for (final item in _pantryItems) {
      if (item.catalogProductId == catalogId) return item;
    }
    return null;
  }

  ShoppingItem? findUncheckedShoppingByCatalogId(String catalogId) {
    for (final item in _shoppingItems) {
      if (item.catalogProductId == catalogId && !item.isChecked) return item;
    }
    return null;
  }

  // ── GESTIÓN DE ALACENA ────────────────────────────────────────────────────

  Future<void> addCatalogToPantry(
    CatalogProduct product, {
    double? quantity,
    StorageLocation? location,
    DateTime? expiryDate,
  }) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final addQty = quantity ?? product.suggestedBuyQuantity;
    final existingIdx = _pantryItems.indexWhere((p) => p.catalogProductId == product.id);

    late PantryItem updatedItem;
    if (existingIdx >= 0) {
      final current = _pantryItems[existingIdx];
      final freshExpiry = expiryDate ?? today.add(Duration(days: product.defaultShelfLifeDays));
      final effectiveExpiry = (current.quantity > 0.001 &&
              current.expiryDate != null &&
              !current.expiryDate!.isBefore(today) &&
              current.expiryDate!.isBefore(freshExpiry))
          ? current.expiryDate
          : freshExpiry;

      updatedItem = current.copyWith(
        quantity: current.quantity + addQty,
        location: location ?? current.location,
        expiryDate: effectiveExpiry,
        updatedAt: now,
      );
      _pantryItems[existingIdx] = updatedItem;
    } else {
      updatedItem = PantryItem(
        id: 'pan_${product.id}_${now.microsecondsSinceEpoch}',
        catalogProductId: product.id,
        name: product.name,
        emoji: product.emoji,
        category: product.category,
        location: location ?? product.defaultLocation,
        unit: product.defaultUnit,
        quantity: addQty,
        minStock: product.suggestedMinStock,
        dailyConsumptionRate: product.estimatedDailyUse,
        updatedAt: now,
        autoRestock: true,
        expiryDate: expiryDate ?? today.add(Duration(days: product.defaultShelfLifeDays)),
        defaultShelfLifeDays: product.defaultShelfLifeDays,
      );
      _pantryItems.insert(0, updatedItem);
    }

    _shoppingItems = _engine.syncAutoRestockForItem(
      item: updatedItem,
      currentShopping: _shoppingItems,
      catalogEntry: product,
      now: now,
    );

    notifyListeners();
    await _persist();
  }

  /// Ajusta rápidamente la cantidad con los botones `+` y `-` aprendiendo el ritmo de consumo
  /// y activando la Auto-Lista de la Compra si baja del mínimo configurado.
  Future<bool> adjustPantryQuantity(String pantryId, double delta) async {
    final idx = _pantryItems.indexWhere((p) => p.id == pantryId);
    if (idx < 0) return false;

    final now = DateTime.now();
    final current = _pantryItems[idx];
    final wasAboveMin = current.quantity > current.minStock;
    final newQty = math.max(0.0, current.quantity + delta);
    final consumed = math.max(0.0, current.quantity - newQty);

    final updatedRate = consumed > 0
        ? _engine.calculateUpdatedConsumptionRate(
            item: current,
            consumedAmount: consumed,
            now: now,
          )
        : current.dailyConsumptionRate;

    final updated = current.copyWith(
      quantity: newQty,
      dailyConsumptionRate: updatedRate,
      lastConsumedAt: consumed > 0 ? now : current.lastConsumedAt,
      updatedAt: now,
    );

    _pantryItems[idx] = updated;

    final beforeLen = _shoppingItems.length;
    _shoppingItems = _engine.syncAutoRestockForItem(
      item: updated,
      currentShopping: _shoppingItems,
      catalogEntry: catalogById[updated.catalogProductId],
      now: now,
    );
    final triggeredAutoShopping =
        _shoppingItems.length > beforeLen || (wasAboveMin && updated.isLowStock && updated.autoRestock);

    notifyListeners();
    await _persist();
    return triggeredAutoShopping;
  }

  Future<void> updatePantryItem(PantryItem updated) async {
    final idx = _pantryItems.indexWhere((p) => p.id == updated.id);
    if (idx < 0) return;

    final now = DateTime.now();
    final stamped = updated.copyWith(updatedAt: now);
    _pantryItems[idx] = stamped;

    _shoppingItems = _engine.syncAutoRestockForItem(
      item: stamped,
      currentShopping: _shoppingItems,
      catalogEntry: catalogById[stamped.catalogProductId],
      now: now,
    );

    notifyListeners();
    await _persist();
  }

  Future<void> removePantryItem(String pantryId) async {
    _pantryItems.removeWhere((p) => p.id == pantryId);
    notifyListeners();
    await _persist();
  }

  // ── GESTIÓN DE LISTA DE LA COMPRA Y MODO SUPERMERCADO ─────────────────────

  Future<void> addCatalogToShopping(
    CatalogProduct product, {
    double? quantity,
    String? reason,
    bool isAutoAdded = false,
  }) async {
    final now = DateTime.now();
    final addQty = quantity ?? product.suggestedBuyQuantity;
    final existingIdx = _shoppingItems.indexWhere(
      (s) => s.catalogProductId == product.id && !s.isChecked,
    );

    if (existingIdx >= 0) {
      final current = _shoppingItems[existingIdx];
      _shoppingItems[existingIdx] = current.copyWith(
        quantity: current.quantity + addQty,
        isAutoAdded: current.isAutoAdded && isAutoAdded,
        reason: reason ?? current.reason,
      );
    } else {
      _shoppingItems.insert(
        0,
        ShoppingItem(
          id: 'shop_${product.id}_${now.microsecondsSinceEpoch}',
          catalogProductId: product.id,
          name: product.name,
          emoji: product.emoji,
          category: product.category,
          targetLocation: product.defaultLocation,
          defaultShelfLifeDays: product.defaultShelfLifeDays,
          unit: product.defaultUnit,
          quantity: addQty,
          addedAt: now,
          isAutoAdded: isAutoAdded,
          reason: reason,
        ),
      );
    }

    notifyListeners();
    await _persist();
  }

  Future<void> toggleShoppingChecked(String shoppingId) async {
    final idx = _shoppingItems.indexWhere((s) => s.id == shoppingId);
    if (idx < 0) return;
    final current = _shoppingItems[idx];
    _shoppingItems[idx] = current.copyWith(isChecked: !current.isChecked);
    notifyListeners();
    await _persist();
  }

  Future<void> adjustShoppingQuantity(String shoppingId, double delta) async {
    final idx = _shoppingItems.indexWhere((s) => s.id == shoppingId);
    if (idx < 0) return;
    final current = _shoppingItems[idx];
    final nextQty = current.quantity + delta;
    if (nextQty <= 0.0001) {
      _shoppingItems.removeAt(idx);
    } else {
      _shoppingItems[idx] = current.copyWith(quantity: nextQty, isAutoAdded: false);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> removeShoppingItem(String shoppingId) async {
    _shoppingItems.removeWhere((s) => s.id == shoppingId);
    notifyListeners();
    await _persist();
  }

  /// Vuelca de un toque todos los productos marcados en el carrito directamente a la Alacena.
  Future<int> completeSupermarketCheckout() async {
    final result = _engine.checkoutCartToPantry(
      currentPantry: _pantryItems,
      currentShopping: _shoppingItems,
      catalogById: catalogById,
    );
    if (result.movedCount == 0) return 0;

    _pantryItems = result.updatedPantry;
    _shoppingItems = result.remainingShopping;

    notifyListeners();
    await _persist();
    return result.movedCount;
  }

  // ── CREACIÓN MANUAL DE PRODUCTOS PERSONALIZADOS ───────────────────────────

  Future<CatalogProduct> createCustomCatalogProduct({
    required String name,
    required String emoji,
    required ProductCategory category,
    required StorageLocation defaultLocation,
    required MeasurementUnit defaultUnit,
    required int shelfLifeDays,
    required double suggestedMinStock,
    required double suggestedBuyQuantity,
  }) async {
    final sanitizedName = _security.sanitizeUserText(name, maxLength: 60);
    final sanitizedEmoji = _security.sanitizeUserText(emoji, maxLength: 8);
    final id = 'custom_${DateTime.now().microsecondsSinceEpoch}';
    final custom = CatalogProduct(
      id: id,
      name: sanitizedName.isEmpty ? 'Producto' : sanitizedName,
      emoji: sanitizedEmoji.isEmpty ? category.emoji : sanitizedEmoji,
      category: category,
      defaultLocation: defaultLocation,
      defaultUnit: defaultUnit,
      defaultShelfLifeDays: shelfLifeDays.clamp(1, 1095),
      suggestedMinStock: suggestedMinStock.clamp(0.0, 99999.0),
      suggestedBuyQuantity: suggestedBuyQuantity.clamp(0.01, 99999.0),
      estimatedDailyUse: math.max(defaultUnit.step * 0.1, suggestedBuyQuantity / 7),
      isCustom: true,
    );
    _customCatalog.insert(0, custom);
    notifyListeners();
    await _persist();
    return custom;
  }

  // ── RECETAS INTELIGENTES ("¿QUÉ COCINO HOY?") ─────────────────────────────

  /// Añade con un solo toque todos los ingredientes que faltan para una receta a la compra.
  Future<int> addMissingRecipeIngredientsToShopping(RecipeRecommendation rec) async {
    var added = 0;
    final catalogMap = catalogById;

    for (final status in rec.ingredientStatuses) {
      if (status.isSatisfied || status.ingredient.optional) continue;
      final catalogProduct = catalogMap[status.ingredient.catalogProductId];
      if (catalogProduct != null) {
        final buyQty = math.max(
          catalogProduct.suggestedBuyQuantity,
          _engine.convertUnitQuantity(
            amount: status.missingQuantity,
            from: status.ingredient.unit,
            to: catalogProduct.defaultUnit,
          ),
        );
        await addCatalogToShopping(
          catalogProduct,
          quantity: buyQty,
          reason: 'Para ${rec.recipe.title}',
        );
        added++;
      } else {
        final now = DateTime.now();
        _shoppingItems.insert(
          0,
          ShoppingItem(
            id: 'shop_rec_${now.microsecondsSinceEpoch}_$added',
            catalogProductId: status.ingredient.catalogProductId,
            name: status.ingredient.name,
            emoji: rec.recipe.emoji,
            category: ProductCategory.other,
            targetLocation: StorageLocation.despensa,
            defaultShelfLifeDays: 7,
            unit: status.ingredient.unit,
            quantity: math.max(status.ingredient.unit.step, status.missingQuantity),
            addedAt: now,
            reason: 'Para ${rec.recipe.title}',
          ),
        );
        added++;
      }
    }

    if (added > 0) {
      notifyListeners();
      await _persist();
    }
    return added;
  }

  /// Descuenta automáticamente de la alacena los ingredientes empleados al cocinar una receta,
  /// actualiza tasas de consumo y dispara la Auto-Lista si algún básico queda bajo mínimos.
  Future<int> cookRecipe(Recipe recipe) async {
    final now = DateTime.now();
    var autoAddedCount = 0;
    final beforeShoppingIds = _shoppingItems.map((s) => s.id).toSet();

    for (final ing in recipe.ingredients) {
      final idx = _pantryItems.indexWhere((p) => p.catalogProductId == ing.catalogProductId);
      if (idx < 0) continue;

      final current = _pantryItems[idx];
      final deductInPantryUnit = _engine.convertUnitQuantity(
        amount: ing.quantity,
        from: ing.unit,
        to: current.unit,
      );
      if (deductInPantryUnit <= 0) continue;

      final newQty = math.max(0.0, current.quantity - deductInPantryUnit);
      final actualConsumed = current.quantity - newQty;
      final newRate = _engine.calculateUpdatedConsumptionRate(
        item: current,
        consumedAmount: actualConsumed,
        now: now,
      );

      final updated = current.copyWith(
        quantity: newQty,
        dailyConsumptionRate: newRate,
        lastConsumedAt: now,
        updatedAt: now,
      );
      _pantryItems[idx] = updated;

      _shoppingItems = _engine.syncAutoRestockForItem(
        item: updated,
        currentShopping: _shoppingItems,
        catalogEntry: catalogById[updated.catalogProductId],
        now: now,
      );
    }

    for (final s in _shoppingItems) {
      if (!beforeShoppingIds.contains(s.id)) {
        autoAddedCount++;
      }
    }

    notifyListeners();
    await _persist();
    return autoAddedCount;
  }

  Future<void> addCustomRecipe(Recipe recipe) async {
    final cleanTitle = _security.sanitizeUserText(recipe.title, maxLength: 80);
    final cleanSteps = recipe.steps
        .map((s) => _security.sanitizeUserText(s, maxLength: 240))
        .where((s) => s.isNotEmpty)
        .toList();
    final sanitized = Recipe(
      id: recipe.id,
      title: cleanTitle.isEmpty ? 'Receta casera' : cleanTitle,
      emoji: recipe.emoji,
      prepMinutes: recipe.prepMinutes.clamp(1, 600),
      servings: recipe.servings.clamp(1, 30),
      ingredients: recipe.ingredients,
      steps: cleanSteps.isEmpty
          ? ['Prepara y cocina los ingredientes seleccionados a tu gusto.']
          : cleanSteps,
      tags: recipe.tags,
      isCustom: true,
    );
    _customRecipes.insert(0, sanitized);
    notifyListeners();
    await _persist();
  }

  // ── UTILIDADES DE CONFIGURACIÓN ───────────────────────────────────────────

  Future<void> clearAllInventory() async {
    _pantryItems = [];
    _shoppingItems = [];
    notifyListeners();
    await _persist();
  }

  Future<void> loadDemoData() async {
    final demo = createDemoStarterSnapshot();
    _pantryItems = List<PantryItem>.from(demo.pantryItems);
    _shoppingItems = List<ShoppingItem>.from(demo.shoppingItems);
    notifyListeners();
    await _persist();
  }
}
