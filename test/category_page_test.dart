import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scandine/features/cart/cart_notifier.dart';
import 'package:scandine/data/models/product.dart';
import 'package:scandine/data/repositories/product_repository.dart';
import 'package:scandine/features/menu/category_page.dart';
import 'package:scandine/features/menu/product_detail_page.dart';

void main() {
  testWidgets('filters products by category and opens the product detail', (
    tester,
  ) async {
    final products = [
      Product(
        id: 'pizza',
        name: 'Margherita Pizza',
        description: 'Tomato and basil',
        price: 199,
        categoryId: 'Pizza',
        prepMinutes: 15,
        calories: 350,
      ),
      Product(
        id: 'tea',
        name: 'Tea',
        description: 'Freshly brewed',
        price: 20,
        categoryId: 'Beverages',
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productsStreamProvider.overrideWith((ref) => Stream.value(products)),
        ],
        child: const MaterialApp(home: CategoryPage(categoryId: 'Pizza')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Margherita Pizza'), findsOneWidget);
    expect(find.text('Tea'), findsNothing);

    await tester.tap(find.text('Margherita Pizza'));
    await tester.pumpAndSettle();

    expect(find.byType(ProductDetailPage), findsOneWidget);
    expect(find.text('Tomato and basil'), findsOneWidget);
    expect(find.text('15 min'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(ProductDetailPage)),
    );
    await tester.tap(find.text('Add to cart'));
    await tester.pump();

    expect(container.read(cartProvider), hasLength(1));
    expect(container.read(cartProvider).single.name, 'Margherita Pizza');
  });
}
