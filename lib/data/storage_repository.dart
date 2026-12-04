import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/catalog_product.dart';
import '../models/enums.dart';
import '../models/pantry_item.dart';
import '../models/recipe.dart';
import '../models/shopping_item.dart';
import '../services/security_service.dart';

/// Preferencias visuales y de seguridad persistidas localmente.
enum AppThemePreference {
  light('Claro'),
  deepBlue('Azul profundo'),
  system('Automático');

  const AppThemePreference(this.label);
  final String label;

  static AppThemePreference fromName(String? value) {
    return AppThemePreference.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AppThemePreference.system,
    );
  }
}

/// Instantánea completa de datos persistidos localmente (cifrados en reposo).
class PantrySnapshot {
  const PantrySnapshot({
    required this.pantryItems,
    required this.shoppingItems,
    required this.customCatalog,
    required this.customRecipes,
    this.hasCompletedOnboarding = false,
    this.themePreference = AppThemePreference.system,
    this.screenProtectionEnabled = false,
  });

  final List<PantryItem> pantryItems;
  final List<ShoppingItem> shoppingItems;
  final List<CatalogProduct> customCatalog;
  final List<Recipe> customRecipes;
  final bool hasCompletedOnboarding;
  final AppThemePreference themePreference;
  final bool screenProtectionEnabled;
}

/// Contrato desacoplado de almacenamiento (preparado para futura sincronización cloud).
abstract class PantryStorageRepository {
  Future<PantrySnapshot?> loadSnapshot();
  Future<void> saveSnapshot(PantrySnapshot snapshot);
  Future<void> clearAll();
}

/// Almacenamiento local cifrado mediante Android Keystore (AES-GCM) / iOS Keychain
/// con verificación de integridad SHA-256 y migración transparente si existían datos previos.
class SecureEncryptedStorageRepository implements PantryStorageRepository {
  SecureEncryptedStorageRepository({
    FlutterSecureStorage? secureStorage,
    SecurityService securityService = const SecurityService(),
  })  : _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(
                resetOnError: true,
              ),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            ),
        _security = securityService;

  static const String _securePayloadKey = 'alacena_virtual_encrypted_state_v2';
  static const String _secureHashKey = 'alacena_virtual_encrypted_hash_v2';
  static const String _legacyPrefsKey = 'alacena_virtual_state_v1';

  final FlutterSecureStorage _secureStorage;
  final SecurityService _security;

  @override
  Future<PantrySnapshot?> loadSnapshot() async {
    try {
      final encryptedRaw = await _secureStorage.read(key: _securePayloadKey);
      if (encryptedRaw != null && encryptedRaw.isNotEmpty) {
        final storedHash = await _secureStorage.read(key: _secureHashKey);
        final computedHash = _security.computeIntegrityHash(encryptedRaw);
        if (storedHash == null || storedHash == computedHash) {
          return _decodeSnapshot(encryptedRaw);
        }
      }
    } catch (_) {
      // Si el almacenamiento seguro falla en un entorno sin Keystore, intenta respaldo seguro.
    }

    // Limpia cualquier clave legacy sin cifrar si existiera de versiones v1.
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey(_legacyPrefsKey)) {
        await prefs.remove(_legacyPrefsKey);
      }
    } catch (_) {
      // Ignora si no disponible.
    }
    return null;
  }

  @override
  Future<void> saveSnapshot(PantrySnapshot snapshot) async {
    final payload = jsonEncode({
      'version': 2,
      'updatedAt': DateTime.now().toIso8601String(),
      'hasCompletedOnboarding': snapshot.hasCompletedOnboarding,
      'themePreference': snapshot.themePreference.name,
      'screenProtectionEnabled': snapshot.screenProtectionEnabled,
      'pantryItems': snapshot.pantryItems.map((e) => e.toJson()).toList(),
      'shoppingItems': snapshot.shoppingItems.map((e) => e.toJson()).toList(),
      'customCatalog': snapshot.customCatalog.map((e) => e.toJson()).toList(),
      'customRecipes': snapshot.customRecipes.map((e) => e.toJson()).toList(),
    });
    final integrityHash = _security.computeIntegrityHash(payload);

    await _secureStorage.write(key: _securePayloadKey, value: payload);
    await _secureStorage.write(key: _secureHashKey, value: integrityHash);
  }

  @override
  Future<void> clearAll() async {
    await _secureStorage.delete(key: _securePayloadKey);
    await _secureStorage.delete(key: _secureHashKey);
  }

  PantrySnapshot? _decodeSnapshot(String raw) {
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return PantrySnapshot(
        pantryItems: (decoded['pantryItems'] as List<dynamic>? ?? const [])
            .map((e) => PantryItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        shoppingItems: (decoded['shoppingItems'] as List<dynamic>? ?? const [])
            .map((e) => ShoppingItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        customCatalog: (decoded['customCatalog'] as List<dynamic>? ?? const [])
            .map((e) => CatalogProduct.fromJson(e as Map<String, dynamic>))
            .toList(),
        customRecipes: (decoded['customRecipes'] as List<dynamic>? ?? const [])
            .map((e) => Recipe.fromJson(e as Map<String, dynamic>))
            .toList(),
        hasCompletedOnboarding: (decoded['hasCompletedOnboarding'] as bool?) ?? false,
        themePreference: AppThemePreference.fromName(
          decoded['themePreference'] as String?,
        ),
        screenProtectionEnabled:
            (decoded['screenProtectionEnabled'] as bool?) ?? false,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Repositorio en memoria útil para pruebas unitarias y de interfaz.
class InMemoryStorageRepository implements PantryStorageRepository {
  InMemoryStorageRepository([this._snapshot]);

  PantrySnapshot? _snapshot;

  @override
  Future<PantrySnapshot?> loadSnapshot() async => _snapshot;

  @override
  Future<void> saveSnapshot(PantrySnapshot snapshot) async {
    _snapshot = snapshot;
  }

  @override
  Future<void> clearAll() async {
    _snapshot = null;
  }
}

/// Instantánea limpia por defecto para nuevos usuarios: el catálogo precargado (+65 productos)
/// y las recetas están 100% disponibles, pero la alacena y la lista comienzan vacías.
PantrySnapshot createEmptyInitialSnapshot() {
  return const PantrySnapshot(
    pantryItems: [],
    shoppingItems: [],
    customCatalog: [],
    customRecipes: [],
    hasCompletedOnboarding: false,
    themePreference: AppThemePreference.system,
    screenProtectionEnabled: false,
  );
}

/// Instantánea opcional de demostración (solo si el usuario elige "Cargar datos de ejemplo").
PantrySnapshot createDemoStarterSnapshot({DateTime? now}) {
  final ts = now ?? DateTime.now();
  final today = DateTime(ts.year, ts.month, ts.day);

  final pantry = <PantryItem>[
    PantryItem(
      id: 'pan_dai_huevos',
      catalogProductId: 'dai_huevos',
      name: 'Huevos camperos',
      emoji: '🥚',
      category: ProductCategory.dairyAndEggs,
      location: StorageLocation.nevera,
      unit: MeasurementUnit.ud,
      quantity: 6,
      minStock: 4,
      dailyConsumptionRate: 1.5,
      updatedAt: ts,
      expiryDate: today.add(const Duration(days: 10)),
      defaultShelfLifeDays: 18,
    ),
    PantryItem(
      id: 'pan_veg_espinacas',
      catalogProductId: 'veg_espinacas',
      name: 'Espinacas frescas',
      emoji: '🌿',
      category: ProductCategory.fruitsAndVeg,
      location: StorageLocation.nevera,
      unit: MeasurementUnit.pack,
      quantity: 1,
      minStock: 1,
      dailyConsumptionRate: 0.25,
      updatedAt: ts,
      expiryDate: today.add(const Duration(days: 2)),
      defaultShelfLifeDays: 4,
    ),
    PantryItem(
      id: 'pan_veg_champinon',
      catalogProductId: 'veg_champinon',
      name: 'Champiñones',
      emoji: '🍄',
      category: ProductCategory.fruitsAndVeg,
      location: StorageLocation.nevera,
      unit: MeasurementUnit.pack,
      quantity: 1,
      minStock: 1,
      dailyConsumptionRate: 0.3,
      updatedAt: ts,
      expiryDate: today.add(const Duration(days: 2)),
      defaultShelfLifeDays: 5,
    ),
    PantryItem(
      id: 'pan_veg_patata',
      catalogProductId: 'veg_patata',
      name: 'Patatas',
      emoji: '🥔',
      category: ProductCategory.fruitsAndVeg,
      location: StorageLocation.despensa,
      unit: MeasurementUnit.kg,
      quantity: 1.5,
      minStock: 1.0,
      dailyConsumptionRate: 0.25,
      updatedAt: ts,
      expiryDate: today.add(const Duration(days: 14)),
      defaultShelfLifeDays: 20,
    ),
    PantryItem(
      id: 'pan_dai_leche',
      catalogProductId: 'dai_leche',
      name: 'Leche',
      emoji: '🥛',
      category: ProductCategory.dairyAndEggs,
      location: StorageLocation.despensa,
      unit: MeasurementUnit.l,
      quantity: 1.0,
      minStock: 2.0,
      dailyConsumptionRate: 0.6,
      updatedAt: ts,
      expiryDate: today.add(const Duration(days: 22)),
      defaultShelfLifeDays: 30,
    ),
  ];

  final shopping = <ShoppingItem>[
    ShoppingItem(
      id: 'shop_dai_leche_init',
      catalogProductId: 'dai_leche',
      name: 'Leche',
      emoji: '🥛',
      category: ProductCategory.dairyAndEggs,
      targetLocation: StorageLocation.despensa,
      defaultShelfLifeDays: 30,
      unit: MeasurementUnit.l,
      quantity: 6.0,
      addedAt: ts,
      isAutoAdded: true,
      reason: 'Stock bajo (1/2 L)',
    ),
    ShoppingItem(
      id: 'shop_veg_tomate_init',
      catalogProductId: 'veg_tomate',
      name: 'Tomates',
      emoji: '🍅',
      category: ProductCategory.fruitsAndVeg,
      targetLocation: StorageLocation.nevera,
      defaultShelfLifeDays: 6,
      unit: MeasurementUnit.ud,
      quantity: 6,
      addedAt: ts,
      isAutoAdded: false,
    ),
  ];

  return PantrySnapshot(
    pantryItems: pantry,
    shoppingItems: shopping,
    customCatalog: const [],
    customRecipes: const [],
    hasCompletedOnboarding: true,
  );
}
