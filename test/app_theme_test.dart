import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:scandine/core/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  test('provides Material 3 light and dark themes with shared styling', () {
    expect(AppTheme.light.useMaterial3, isTrue);
    expect(AppTheme.light.colorScheme.brightness, Brightness.light);
    expect(AppTheme.light.colorScheme.primary, AppPalette.deepGreen);
    expect(AppTheme.light.colorScheme.secondary, AppPalette.tomato);
    expect(
      AppTheme.light.textTheme.bodyMedium?.fontFamily,
      startsWith('Poppins'),
    );

    expect(AppTheme.dark.useMaterial3, isTrue);
    expect(AppTheme.dark.colorScheme.brightness, Brightness.dark);
    expect(AppTheme.dark.navigationBarTheme.height, 72);
    expect(AppTheme.dark.cardTheme.shape, isNotNull);
  });
}
