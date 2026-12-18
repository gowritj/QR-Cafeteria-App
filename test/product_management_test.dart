import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scandine/data/models/category.dart';
import 'package:scandine/data/models/product.dart';
import 'package:scandine/data/repositories/category_repository.dart';
import 'package:scandine/data/repositories/product_repository.dart';
import 'package:scandine/features/staff/product_editor_page.dart';
import 'package:scandine/features/staff/product_management_page.dart';

void main() {
  testWidgets('staff can toggle product availability', (tester) async {
    final product = _product();
    final repository = _FakeProductRepository([product]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          productsStreamProvider.overrideWith((ref) => Stream.value([product])),
          productRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: ProductManagementPage()),
      ),
    );
    await tester.pumpAndSettle();

    final availabilitySwitch = tester.widget<SwitchListTile>(
      find.byType(SwitchListTile),
    );
    availabilitySwitch.onChanged!(false);
    await tester.pump();

    expect(repository.availabilityUpdate, ('item-1', false));
  });

  testWidgets('editing a product uses the category ID and shared schema', (
    tester,
  ) async {
    final product = _product();
    final repository = _FakeProductRepository([product]);
    final category = const Category(
      id: 'beverages',
      title: 'Beverages',
      image: 'assets/images/beverages.jpg',
      order: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesStreamProvider.overrideWith(
            (ref) => Stream.value([category]),
          ),
          productRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ProductEditorPage(product: product),
                    ),
                  );
                },
                child: const Text('Open editor'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();
    final formScrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Vegetarian'),
      300,
      scrollable: formScrollable,
    );
    await tester.pumpAndSettle();
    final vegetarianSwitch = find.ancestor(
      of: find.text('Vegetarian'),
      matching: find.byType(SwitchListTile),
    );
    tester.widget<SwitchListTile>(vegetarianSwitch).onChanged!(true);
    await tester.scrollUntilVisible(
      find.text('Save changes'),
      300,
      scrollable: formScrollable,
    );
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(repository.updatedProduct?.id, product.id);
    expect(repository.updatedProduct?.categoryId, 'beverages');
    expect(repository.updatedProduct?.isVeg, isTrue);
    expect(repository.updatedProduct?.assetPath, product.assetPath);
  });
}

Product _product() {
  return Product(
    id: 'item-1',
    name: 'Lime Soda',
    description: 'Fresh lime drink',
    price: 60,
    assetPath: 'assets/images/beverage_lime.jpg',
    categoryId: 'beverages',
  );
}

class _FakeProductRepository implements ProductRepository {
  _FakeProductRepository(this.products);

  final List<Product> products;
  Product? updatedProduct;
  (String, bool)? availabilityUpdate;

  @override
  String newProductId() => 'new-product';

  @override
  Stream<List<Product>> watchProducts() => Stream.value(products);

  @override
  Future<void> createProduct(Product product) async {}

  @override
  Future<void> updateProduct(Product product) async {
    updatedProduct = product;
  }

  @override
  Future<void> deleteProduct(String productId) async {}

  @override
  Future<void> setAvailability(String productId, bool inStock) async {
    availabilityUpdate = (productId, inStock);
  }
}
