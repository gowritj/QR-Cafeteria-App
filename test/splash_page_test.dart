import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scandine/data/repositories/auth_repository.dart';
import 'package:scandine/features/auth/splash_page.dart';

void main() {
  testWidgets('shows scan and staff actions without a fixed splash delay', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentStaffOrAdminRoleProvider.overrideWith((ref) async => null),
        ],
        child: const MaterialApp(home: SplashPage()),
      ),
    );

    expect(find.text('Scan table QR'), findsOneWidget);
    expect(find.text('Staff / Admin sign in'), findsOneWidget);
  });

  testWidgets('routes a restored staff session to the staff dashboard', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentStaffOrAdminRoleProvider.overrideWith((ref) async => 'staff'),
        ],
        child: const MaterialApp(home: SplashPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Staff Dashboard'), findsOneWidget);
  });
}
