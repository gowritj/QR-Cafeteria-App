import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scandine/data/models/cart_item.dart';
import 'package:scandine/data/models/category.dart';
import 'package:scandine/data/models/product.dart';

void main() {
  group('CartItem', () {
    test('round trips data and copies fields', () {
      const item = CartItem(
        name: 'Tea',
        price: 20,
        image: 'assets/images/tea.jpg',
        quantity: 2,
      );

      final restored = CartItem.fromMap(item.toMap());
      final copy = item.copyWith(quantity: 3);

      expect(restored.name, 'Tea');
      expect(restored.price, 20);
      expect(restored.image, 'assets/images/tea.jpg');
      expect(restored.quantity, 2);
      expect(copy.quantity, 3);
      expect(item.quantity, 2);
    });
  });

  group('Product', () {
    test('round trips Firestore data and copies fields', () {
      final createdAt = DateTime(2026, 6, 1);
      final product = Product.fromMap({
        'id': 'tea',
        'name': 'Tea',
        'description': 'Hot tea',
        'price': 20,
        'imageUrl': 'https://example.com/tea.jpg',
        'categoryId': 'drinks',
        'isVeg': true,
        'spiceLevel': 0,
        'prepMinutes': 3,
        'calories': 40,
        'allergens': ['milk'],
        'tags': ['hot'],
        'rating': 4.5,
        'ratingCount': 12,
        'inStock': true,
        'isPopular': false,
        'addOns': [
          {'name': 'Extra milk', 'price': 5},
        ],
        'createdAt': Timestamp.fromDate(createdAt),
      });

      final serialized = product.toMap();
      final restored = Product.fromMap(serialized);
      final copy = product.copyWith(price: 25, isPopular: true);

      expect(restored.id, 'tea');
      expect(restored.categoryId, 'drinks');
      expect(restored.createdAt, createdAt);
      expect(restored.addOns.single['price'], 5);
      expect(copy.price, 25);
      expect(copy.isPopular, isTrue);
      expect(product.price, 20);
    });

    test('accepts document IDs and legacy category fields', () {
      final product = Product.fromMap({
        'name': 'Coffee',
        'description': '',
        'price': 30,
        'category': 'drinks',
      }, id: 'coffee');

      expect(product.id, 'coffee');
      expect(product.categoryId, 'drinks');
      expect(product.inStock, isTrue);
      expect(product.tags, isEmpty);
    });
  });

  group('Category', () {
    test('round trips data and copies fields', () {
      final category = Category.fromMap({
        'id': 'drinks',
        'title': 'Drinks',
        'image': 'assets/images/drinks.jpg',
        'order': 2,
      });

      final restored = Category.fromMap(category.toMap());
      final copy = category.copyWith(order: 3);

      expect(restored.id, 'drinks');
      expect(restored.title, 'Drinks');
      expect(restored.order, 2);
      expect(copy.order, 3);
      expect(category.order, 2);
    });
  });
}
