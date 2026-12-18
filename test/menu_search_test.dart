import 'package:scandine/data/repositories/category_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scandine/features/menu/menu_page.dart';
import 'package:scandine/data/models/product.dart';
import 'package:scandine/data/repositories/product_repository.dart';

void main() {
  testWidgets('menu search matches product names, descriptions, and tags', (
    tester,
  ) async {
    final products = [
      Product(
        id: 'lime-soda',
        name: 'Lime Soda',
        description: 'Minty fresh drink',
        price: 60,
        categoryId: 'beverages',
        tags: const ['citrus', 'summer'],
      ),
      Product(
        id: 'veg-biryani',
        name: 'Veg Biryani',
        description: 'Aromatic rice',
        price: 180,
        categoryId: 'biryani',
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesStreamProvider.overrideWith((ref) => Stream.value([])),
          productsStreamProvider.overrideWith((ref) => Stream.value(products)),
        ],
        child: const MaterialApp(home: MenuPage(tableId: '12')),
      ),
    );
    await tester.pumpAndSettle();

    final searchField = find.byType(TextField).first;
    await tester.enterText(searchField, 'lime soda');
    await tester.pumpAndSettle();
    expect(find.text('Lime Soda'), findsOneWidget);
    expect(find.text('Veg Biryani'), findsNothing);

    await tester.enterText(searchField, 'minty fresh');
    await tester.pumpAndSettle();
    expect(find.text('Lime Soda'), findsOneWidget);

    await tester.enterText(searchField, 'citrus');
    await tester.pumpAndSettle();
    expect(find.text('Lime Soda'), findsOneWidget);

    await tester.enterText(searchField, 'beverages');
    await tester.pumpAndSettle();
    expect(find.text('Lime Soda'), findsOneWidget);
  });
}
