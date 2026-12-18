import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scandine/features/cart/cart_notifier.dart';
import 'package:scandine/data/models/coupon.dart';
import 'package:scandine/data/services/pricing_service.dart';

void main() {
  group('PricingService', () {
    const service = PricingService();
    const config = PricingConfig(gstPercent: 5, platformFee: 10);
    final now = DateTime(2026, 6, 1);

    test('calculates GST and platform fee without a coupon', () {
      final pricing = service.calculate(
        lineTotals: [100, 100],
        config: config,
        now: now,
      );

      expect(pricing.subtotal, 200);
      expect(pricing.gstPercent, 5);
      expect(pricing.gst, 10);
      expect(pricing.platformFee, 10);
      expect(pricing.discount, 0);
      expect(pricing.total, 220);
    });

    test('applies a percent coupon to subtotal', () {
      final pricing = service.calculate(
        lineTotals: [100, 100],
        config: config,
        coupon: _coupon(
          type: 'percent',
          value: 10,
          minCart: 200,
          expiresAt: DateTime(2027),
        ),
        now: now,
      );

      expect(pricing.discount, 20);
      expect(pricing.total, 200);
    });

    test('applies a flat coupon without reducing total below fees', () {
      final pricing = service.calculate(
        lineTotals: [50],
        config: config,
        coupon: _coupon(type: 'flat', value: 100, expiresAt: DateTime(2027)),
        now: now,
      );

      expect(pricing.discount, 50);
      expect(pricing.gst, 3);
      expect(pricing.platformFee, 10);
      expect(pricing.total, 13);
    });

    test('rejects a coupon when the cart is below its minimum', () {
      final coupon = _coupon(
        type: 'flat',
        value: 10,
        minCart: 100,
        expiresAt: DateTime(2027),
      );

      expect(
        () => service.validateCoupon(coupon: coupon, subtotal: 99, now: now),
        throwsA(isA<CouponValidationException>()),
      );
      expect(
        service
            .calculate(
              lineTotals: [99],
              config: config,
              coupon: coupon,
              now: now,
            )
            .discount,
        0,
      );
    });

    test('rejects a coupon at its expiry time', () {
      final expiresAt = DateTime(2026, 6, 1);
      final coupon = _coupon(type: 'percent', value: 10, expiresAt: expiresAt);

      expect(
        () => service.validateCoupon(
          coupon: coupon,
          subtotal: 100,
          now: expiresAt,
        ),
        throwsA(isA<CouponValidationException>()),
      );
      expect(
        service
            .calculate(
              lineTotals: [100],
              config: config,
              coupon: coupon,
              now: expiresAt,
            )
            .discount,
        0,
      );
    });

    test('uses the pricing defaults when configuration fields are absent', () {
      final pricing = service.calculate(
        lineTotals: [100],
        config: PricingConfig.fromMap({}),
        now: now,
      );

      expect(pricing.gstPercent, 5);
      expect(pricing.gst, 5);
      expect(pricing.platformFee, 10);
      expect(pricing.total, 115);
    });
  });

  group('CartNotifier', () {
    late ProviderContainer container;
    late CartNotifier cart;

    setUp(() {
      container = ProviderContainer();
      cart = container.read(cartProvider.notifier);
    });

    tearDown(() {
      container.dispose();
    });

    test('starts empty and aggregates duplicate additions', () {
      expect(container.read(cartProvider), isEmpty);
      expect(cart.count, 0);
      expect(cart.total, 0);

      cart.addItem('Tea', 20, 'tea.jpg', 1);
      cart.addItem('Tea', 20, 'tea.jpg', 2);

      expect(cart.quantityFor('Tea'), 3);
      expect(cart.count, 3);
      expect(cart.total, 60);
      expect(container.read(cartCountProvider), 3);
      expect(container.read(cartTotalProvider), 60);
    });

    test('increments and decrements quantity, removing at zero', () {
      cart.addItem('Tea', 20, 'tea.jpg', 1);

      cart.increment('Tea');
      expect(cart.quantityFor('Tea'), 2);

      cart.decrement('Tea');
      expect(cart.quantityFor('Tea'), 1);
      cart.decrement('Tea');

      expect(container.read(cartProvider), isEmpty);
      expect(cart.count, 0);
      expect(cart.total, 0);
    });

    test('removes items and ignores operations for missing items', () {
      cart.addItem('Tea', 20, 'tea.jpg', 1);
      cart.addItem('Coffee', 30, 'coffee.jpg', 1);

      cart.removeItem('Tea');
      cart.increment('Missing');
      cart.decrement('Missing');

      expect(container.read(cartProvider).map((item) => item.name), ['Coffee']);
      expect(cart.count, 1);
      expect(cart.total, 30);
    });

    test('restores a removed item at its previous position', () {
      cart.addItem('Tea', 20, 'tea.jpg', 1);
      cart.addItem('Coffee', 30, 'coffee.jpg', 1);
      final removedItem = container.read(cartProvider).first;

      cart.removeItem('Tea');
      cart.restore(removedItem, 0);

      expect(container.read(cartProvider).map((item) => item.name), [
        'Tea',
        'Coffee',
      ]);
      expect(cart.total, 50);
    });

    test('clear removes all items and non-positive additions are ignored', () {
      cart.addItem('Tea', 20, 'tea.jpg', 1);
      cart.addItem('Invalid', 10, 'invalid.jpg', 0);

      expect(container.read(cartProvider), hasLength(1));
      cart.clear();

      expect(container.read(cartProvider), isEmpty);
      expect(cart.count, 0);
      expect(cart.total, 0);
    });
  });
}

Coupon _coupon({
  required String type,
  required int value,
  required DateTime expiresAt,
  int minCart = 0,
}) {
  return Coupon(
    code: 'TEST',
    type: type,
    value: value,
    minCart: minCart,
    expiresAt: expiresAt,
    active: true,
  );
}
