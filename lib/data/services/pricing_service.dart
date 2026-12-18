import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scandine/data/models/coupon.dart';

class PricingConfig {
  const PricingConfig({required this.gstPercent, required this.platformFee});

  static const defaults = PricingConfig(gstPercent: 5, platformFee: 10);

  final double gstPercent;
  final int platformFee;

  factory PricingConfig.fromMap(Map<String, dynamic> map) {
    final gstPercent = map['gstPercent'] ?? defaults.gstPercent;
    final platformFee = map['platformFee'] ?? defaults.platformFee;

    if (gstPercent is! num ||
        !gstPercent.isFinite ||
        gstPercent < 0 ||
        gstPercent > 100) {
      throw const FormatException('Pricing GST percentage must be 0 to 100.');
    }
    if (platformFee is! num || platformFee < 0 || platformFee % 1 != 0) {
      throw const FormatException(
        'Pricing platform fee must be a non-negative integer.',
      );
    }

    return PricingConfig(
      gstPercent: gstPercent.toDouble(),
      platformFee: platformFee.toInt(),
    );
  }
}

class PricingBreakdown {
  const PricingBreakdown({
    required this.subtotal,
    required this.gstPercent,
    required this.gst,
    required this.platformFee,
    required this.discount,
    required this.total,
  });

  final int subtotal;
  final double gstPercent;
  final int gst;
  final int platformFee;
  final int discount;
  final int total;
}

class PricingService {
  const PricingService();

  int subtotalFor(Iterable<int> lineTotals) {
    var subtotal = 0;
    for (final lineTotal in lineTotals) {
      if (lineTotal < 0) {
        throw ArgumentError.value(
          lineTotal,
          'lineTotals',
          'Line totals cannot be negative.',
        );
      }
      subtotal += lineTotal;
    }
    return subtotal;
  }

  void validateCoupon({
    required Coupon coupon,
    required int subtotal,
    DateTime? now,
  }) {
    if (!coupon.active) {
      throw const CouponValidationException('This coupon is not active.');
    }
    if (!(now ?? DateTime.now()).isBefore(coupon.expiresAt)) {
      throw const CouponValidationException('This coupon has expired.');
    }
    if (subtotal < coupon.minCart) {
      throw CouponValidationException(
        'Minimum cart value for this coupon is ₹${coupon.minCart}.',
      );
    }
  }

  PricingBreakdown calculate({
    required Iterable<int> lineTotals,
    required PricingConfig config,
    Coupon? coupon,
    DateTime? now,
  }) {
    final subtotal = subtotalFor(lineTotals);
    final gst = (subtotal * config.gstPercent / 100).round();
    var discount = 0;
    if (coupon != null &&
        coupon.active &&
        subtotal >= coupon.minCart &&
        (now ?? DateTime.now()).isBefore(coupon.expiresAt)) {
      discount = coupon.type == 'percent'
          ? (subtotal * coupon.value / 100).round()
          : coupon.value;
      if (discount > subtotal) discount = subtotal;
    }

    return PricingBreakdown(
      subtotal: subtotal,
      gstPercent: config.gstPercent,
      gst: gst,
      platformFee: config.platformFee,
      discount: discount,
      total: subtotal + gst + config.platformFee - discount,
    );
  }
}

class CouponValidationException implements Exception {
  const CouponValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

final pricingServiceProvider = Provider<PricingService>((ref) {
  return const PricingService();
});
