import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scandine/features/cart/cart_notifier.dart';
import 'package:scandine/data/models/cart_item.dart';

void main() {
  test(
    'custom orders merge only identical variations and restore independently',
    () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final cart = c.read(cartProvider.notifier);
      cart.addItem('Rice', 100, '', 1, productId: 'rice');
      cart.addItem(
        'Rice',
        120,
        '',
        2,
        productId: 'rice',
        addOns: ['Lime'],
        note: 'Less salt',
      );
      cart.addItem(
        'Rice',
        120,
        '',
        1,
        productId: 'rice',
        addOns: ['Lime'],
        note: 'Less salt',
      );
      expect(cart.total, 460);
      final line = c.read(cartProvider).last;
      expect(line.quantity, 3);
      expect(CartItem.fromMap(line.toMap()).key, line.key);
      cart.removeItem(line.key);
      expect(cart.total, 100);
      cart.restore(line, 1);
      expect(cart.total, 460);
    },
  );
  test('products with identical names stay separate', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final cart = c.read(cartProvider.notifier);
    cart.addItem('Tea', 20, '', 1, productId: 'a');
    cart.addItem('Tea', 30, '', 1, productId: 'b');
    cart.decrement('a');
    expect(cart.total, 30);
  });
}
