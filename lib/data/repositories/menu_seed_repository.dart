import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scandine/data/models/category.dart';
import 'package:scandine/data/models/product.dart';

class MenuSeedRepository {
  MenuSeedRepository(this._firestore, this._auth);

  static const markerPath = 'config/menuSeed';

  static const categories = [
    Category(
      id: 'biryani',
      title: 'Biryani',
      image: 'assets/images/biriyani.jpg',
      order: 0,
    ),
    Category(
      id: 'pizza',
      title: 'Pizza',
      image: 'assets/images/pizza.jpg',
      order: 1,
    ),
    Category(
      id: 'sandwich',
      title: 'Sandwich',
      image: 'assets/images/sandwich.jpg',
      order: 2,
    ),
    Category(
      id: 'breads',
      title: 'Breads',
      image: 'assets/images/bread.jpg',
      order: 3,
    ),
    Category(
      id: 'salads',
      title: 'Salads',
      image: 'assets/images/salads.jpg',
      order: 4,
    ),
    Category(
      id: 'beverages',
      title: 'Beverages',
      image: 'assets/images/beverages.jpg',
      order: 5,
    ),
  ];

  static final products = List<Product>.unmodifiable([
    _product(
      'biryani',
      'Chicken Biryani',
      180,
      'assets/images/chicken_biryani.jpg',
      'Aromatic basmati rice with spicy chicken.',
    ),
    _product(
      'biryani',
      'Mutton Biryani',
      250,
      'assets/images/mutton_biryani.jpg',
      'Slow-cooked tender mutton with rich spices.',
    ),
    _product(
      'biryani',
      'Veg Biryani',
      150,
      'assets/images/veg_biryani.jpg',
      'Fresh vegetables cooked with fragrant rice.',
    ),
    _product(
      'biryani',
      'Beef Biryani',
      250,
      'assets/images/beef_biryani.jpg',
      'Tender beef cooked with aromatic spices.',
    ),
    _product(
      'pizza',
      'Margherita Pizza',
      199,
      'assets/images/pizza_margherita.jpg',
      'Classic pizza with fresh tomatoes, mozzarella, and basil.',
    ),
    _product(
      'pizza',
      'Farmhouse Pizza',
      249,
      'assets/images/pizza_farmhouse.jpg',
      'Loaded with veggies, cheese, and rich tomato sauce.',
    ),
    _product(
      'pizza',
      'Pepperoni Pizza',
      299,
      'assets/images/pizza_pepperoni.jpg',
      'Crispy pepperoni with melted cheese on a thin crust.',
    ),
    _product(
      'pizza',
      'Cheese Burst Pizza',
      279,
      'assets/images/pizza_cheese_burst.jpg',
      'Extra cheesy pizza with molten cheese inside the crust.',
    ),
    _product(
      'sandwich',
      'Grilled Chicken Sandwich',
      160,
      'assets/images/sandwich_chicken.jpg',
      'Grilled chicken with lettuce and creamy mayo.',
    ),
    _product(
      'sandwich',
      'Veg Club Sandwich',
      140,
      'assets/images/sandwich_veg.jpg',
      'Triple-layer sandwich with fresh vegetables.',
    ),
    _product(
      'sandwich',
      'Cheese Sandwich',
      120,
      'assets/images/sandwich_cheese.jpg',
      'Toasted bread filled with melted cheese.',
    ),
    _product(
      'sandwich',
      'Paneer Sandwich',
      150,
      'assets/images/sandwich_paneer.jpg',
      'Spicy paneer stuffing with fresh veggies.',
    ),
    _product(
      'breads',
      'Garlic Bread',
      110,
      'assets/images/bread_garlic.jpg',
      'Crispy garlic bread with butter and herbs.',
    ),
    _product(
      'breads',
      'Butter Naan',
      50,
      'assets/images/bread_naan.jpg',
      'Soft naan topped with melted butter.',
    ),
    _product(
      'breads',
      'Plain Roti',
      20,
      'assets/images/bread_roti.jpg',
      'Healthy whole wheat roti.',
    ),
    _product(
      'breads',
      'Cheese Garlic Bread',
      150,
      'assets/images/bread_cheese_garlic.jpg',
      'Garlic bread topped with melted cheese.',
    ),
    _product(
      'salads',
      'Greek Salad',
      180,
      'assets/images/salad_greek.jpg',
      'Fresh vegetables with olives and feta cheese.',
    ),
    _product(
      'salads',
      'Caesar Salad',
      200,
      'assets/images/salad_caesar.jpg',
      'Crisp lettuce with creamy Caesar dressing.',
    ),
    _product(
      'salads',
      'Veg Salad',
      120,
      'assets/images/salad_veg.jpg',
      'Fresh seasonal vegetables with light dressing.',
    ),
    _product(
      'salads',
      'Fruit Salad',
      150,
      'assets/images/salad_fruit.jpg',
      'Mixed fresh fruits with natural sweetness.',
    ),
    _product(
      'beverages',
      'Coca Cola',
      50,
      'assets/images/beverage_coke.jpg',
      'Chilled fizzy soft drink.',
    ),
    _product(
      'beverages',
      'Fresh Lime Soda',
      60,
      'assets/images/beverage_lime.jpg',
      'Refreshing lime soda with mint.',
    ),
    _product(
      'beverages',
      'Cold Coffee',
      120,
      'assets/images/beverage_cold_coffee.jpg',
      'Chilled coffee blended with milk.',
    ),
    _product(
      'beverages',
      'Orange Juice',
      90,
      'assets/images/beverage_orange.jpg',
      'Freshly squeezed orange juice.',
    ),
  ]);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  Future<bool> hasSeededMenu() async {
    await _requireAdmin();
    final marker = await _firestore.doc(markerPath).get();
    return marker.exists;
  }

  Future<void> seedMenu() async {
    final admin = await _requireAdmin();
    final markerReference = _firestore.doc(markerPath);
    final categoryReferences = categories
        .map((category) => _firestore.collection('categories').doc(category.id))
        .toList();
    final productReferences = products
        .map((product) => _firestore.collection('products').doc(product.id))
        .toList();
    final seededAt = Timestamp.now();

    await _firestore.runTransaction((transaction) async {
      final marker = await transaction.get(markerReference);
      if (marker.exists) {
        throw StateError('The default menu has already been seeded.');
      }

      for (final reference in [...categoryReferences, ...productReferences]) {
        final existingDocument = await transaction.get(reference);
        if (existingDocument.exists) {
          throw StateError(
            'Cannot seed because "${reference.path}" already exists. '
            'No menu documents were changed.',
          );
        }
      }

      for (var index = 0; index < categories.length; index++) {
        transaction.set(categoryReferences[index], categories[index].toMap());
      }
      for (var index = 0; index < products.length; index++) {
        transaction.set(
          productReferences[index],
          products[index].copyWith(createdAt: seededAt.toDate()).toMap(),
        );
      }
      transaction.set(markerReference, {
        'seededAt': seededAt,
        'seededBy': admin.uid,
        'categoryCount': categories.length,
        'productCount': products.length,
      });
    });
  }

  Future<User> _requireAdmin() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in with an admin account to seed the menu.');
    }

    final userDocument = await _firestore
        .collection('users')
        .doc(user.uid)
        .get();
    final role = userDocument.data()?['role']?.toString().trim().toLowerCase();
    if (role != 'admin') {
      throw StateError('Only an admin account can seed the menu.');
    }
    return user;
  }

  static Product _product(
    String categoryId,
    String name,
    int price,
    String assetPath,
    String description,
  ) {
    final productId = '$categoryId-${_slugify(name)}';
    return Product(
      id: productId,
      name: name,
      description: description,
      price: price,
      assetPath: assetPath,
      categoryId: categoryId,
    );
  }

  static String _slugify(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
  }
}

final menuSeedRepositoryProvider = Provider<MenuSeedRepository>((ref) {
  return MenuSeedRepository(FirebaseFirestore.instance, FirebaseAuth.instance);
});
