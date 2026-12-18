import 'package:flutter_test/flutter_test.dart';
import 'package:scandine/data/repositories/menu_seed_repository.dart';

void main() {
  test('preserves all original menu products and category assignments', () {
    final products = MenuSeedRepository.products;

    expect(MenuSeedRepository.categories, hasLength(6));
    expect(products, hasLength(24));
    expect(products.map((product) => product.id).toSet(), hasLength(24));

    for (final category in MenuSeedRepository.categories) {
      expect(
        products.where((product) => product.categoryId == category.id),
        hasLength(4),
      );
    }

    final chickenBiryani = products.singleWhere(
      (product) => product.name == 'Chicken Biryani',
    );
    expect(chickenBiryani.price, 180);
    expect(chickenBiryani.assetPath, 'assets/images/chicken_biryani.jpg');
    expect(
      chickenBiryani.description,
      'Aromatic basmati rice with spicy chicken.',
    );
  });
}
