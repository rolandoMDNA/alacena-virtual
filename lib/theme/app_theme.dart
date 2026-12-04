import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

class AppTheme {
  static const Color primaryGreen = Color(0xFF1B6B4A);
  static const Color surfaceWarm = Color(0xFFF7F8F5);
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color urgentCoral = Color(0xFFD84315);
  static const Color warningAmber = Color(0xFFEF6C00);
  static const Color freshEmerald = Color(0xFF2E7D32);

  // Paleta Tema Oscuro "Azul Profundo" (no negro puro, azul marino pizarra descansado)
  static const Color deepBlueBg = Color(0xFF13243A);
  static const Color deepBlueCard = Color(0xFF1C3350);
  static const Color deepBlueElevated = Color(0xFF244063);
  static const Color deepBlueOutline = Color(0xFF33557D);
  static const Color deepBlueAccent = Color(0xFF4CD6A0);
  static const Color deepBlueTextPrimary = Color(0xFFEEF5FC);
  static const Color deepBlueTextSecondary = Color(0xFFA8C1DC);

  static const PageTransitionsTheme _adaptiveTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    },
  );

  static ThemeData lightTheme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primaryGreen,
      brightness: Brightness.light,
      surface: surfaceWarm,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: surfaceWarm,
      pageTransitionsTheme: _adaptiveTransitions,
      appBarTheme: AppBarTheme(
        backgroundColor: surfaceWarm,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.55)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardSurface,
        elevation: 3,
        height: 70,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.8),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  /// Tema oscuro en azul profundo equilibrado (sin negro absoluto) con alto contraste.
  static ThemeData deepBlueDarkTheme() {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: deepBlueAccent,
      brightness: Brightness.dark,
    );

    final scheme = baseScheme.copyWith(
      primary: deepBlueAccent,
      onPrimary: const Color(0xFF0A241A),
      primaryContainer: const Color(0xFF1D4E4B),
      onPrimaryContainer: const Color(0xFFBDF5DC),
      secondary: const Color(0xFF7CC4FA),
      onSecondary: const Color(0xFF0B2239),
      secondaryContainer: const Color(0xFF214266),
      onSecondaryContainer: const Color(0xFFD3E9FD),
      surface: deepBlueBg,
      onSurface: deepBlueTextPrimary,
      onSurfaceVariant: deepBlueTextSecondary,
      surfaceContainerLowest: const Color(0xFF0F1E31),
      surfaceContainerLow: deepBlueCard,
      surfaceContainer: deepBlueCard,
      surfaceContainerHigh: deepBlueElevated,
      surfaceContainerHighest: const Color(0xFF2B4B72),
      outline: const Color(0xFF476A94),
      outlineVariant: deepBlueOutline,
      error: const Color(0xFFFF8A75),
      onError: const Color(0xFF3E0A04),
      errorContainer: const Color(0xFF6B251C),
      onErrorContainer: const Color(0xFFFFDAD4),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: deepBlueBg,
      pageTransitionsTheme: _adaptiveTransitions,
      appBarTheme: const AppBarTheme(
        backgroundColor: deepBlueBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: deepBlueTextPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: deepBlueCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: deepBlueOutline.withValues(alpha: 0.75)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: deepBlueCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: deepBlueElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF172C45),
        elevation: 4,
        height: 70,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: deepBlueElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: deepBlueOutline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: deepBlueOutline.withValues(alpha: 0.85)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.8),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: deepBlueCard,
        selectedColor: scheme.primaryContainer,
        side: const BorderSide(color: deepBlueOutline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: deepBlueElevated,
        contentTextStyle: const TextStyle(color: deepBlueTextPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
