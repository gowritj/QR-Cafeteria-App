import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:scandine/core/theme/app_elevations.dart';
import 'package:scandine/core/theme/app_radii.dart';
import 'package:scandine/core/theme/app_spacing.dart';

abstract final class AppPalette {
  static const Color deepGreen = Color(0xFF1E5B3A);
  static const Color tomato = Color(0xFFE45D3A);
  static const Color tomatoLight = Color(0xFFFF8A65);
  static const Color onTomato = Color(0xFF27120C);
  static const Color warmOrange = Color(0xFFF2A541);
  static const Color warmSurface = Color(0xFFFFFBF5);
  static const Color darkSurface = Color(0xFF111A14);
}

abstract final class AppTheme {
  static final ThemeData light = _buildTheme(
    ColorScheme.fromSeed(
      seedColor: AppPalette.deepGreen,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppPalette.deepGreen,
      onPrimary: Colors.white,
      secondary: AppPalette.tomato,
      onSecondary: AppPalette.onTomato,
      tertiary: AppPalette.warmOrange,
      surface: AppPalette.warmSurface,
    ),
  );

  static final ThemeData dark = _buildTheme(
    ColorScheme.fromSeed(
      seedColor: AppPalette.deepGreen,
      brightness: Brightness.dark,
    ).copyWith(
      secondary: AppPalette.tomatoLight,
      onSecondary: AppPalette.onTomato,
      tertiary: AppPalette.warmOrange,
      surface: AppPalette.darkSurface,
    ),
  );

  static ThemeData _buildTheme(ColorScheme colorScheme) {
    final textTheme = ThemeData(colorScheme: colorScheme).textTheme.apply(
      fontFamily: GoogleFonts.poppins().fontFamily,
      bodyColor: colorScheme.onSurface,
      displayColor: colorScheme.onSurface,
    );
    final roundedShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.lg),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: AppElevations.none,
        scrolledUnderElevation: AppElevations.subtle,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        elevation: AppElevations.subtle,
        margin: const EdgeInsets.all(AppSpacing.xs),
        shape: roundedShape,
        surfaceTintColor: Colors.transparent,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainerHighest,
        selectedColor: colorScheme.secondaryContainer,
        checkmarkColor: colorScheme.onSecondaryContainer,
        labelStyle: textTheme.labelLarge,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        shape: const StadiumBorder(),
        side: BorderSide.none,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          shape: roundedShape,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          shape: roundedShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          shape: roundedShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          shape: roundedShape,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide(color: colorScheme.error, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
        elevation: AppElevations.raised,
        height: 72,
      ),
    );
  }
}
