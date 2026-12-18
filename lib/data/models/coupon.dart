import 'package:cloud_firestore/cloud_firestore.dart';

class Coupon {
  const Coupon({
    required this.code,
    required this.type,
    required this.value,
    required this.minCart,
    required this.expiresAt,
    required this.active,
  });

  final String code;
  final String type;
  final int value;
  final int minCart;
  final DateTime expiresAt;
  final bool active;

  factory Coupon.fromMap(Map<String, dynamic> map) {
    final code = map['code'];
    final type = map['type'];
    final value = map['value'];
    final minCart = map['minCart'];
    final expiresAt = map['expiresAt'];
    final active = map['active'];

    if (code is! String || code.trim().isEmpty) {
      throw const FormatException('Coupon code is missing or invalid.');
    }
    if (type != 'percent' && type != 'flat') {
      throw const FormatException('Coupon type must be percent or flat.');
    }
    if (value is! num || value <= 0 || value % 1 != 0) {
      throw const FormatException('Coupon value must be a positive integer.');
    }
    if (type == 'percent' && value > 100) {
      throw const FormatException('Percentage coupon cannot exceed 100%.');
    }
    if (minCart is! num || minCart < 0 || minCart % 1 != 0) {
      throw const FormatException(
        'Coupon minCart must be a non-negative integer.',
      );
    }
    if (expiresAt is! Timestamp) {
      throw const FormatException('Coupon expiry date is missing or invalid.');
    }
    if (active is! bool) {
      throw const FormatException(
        'Coupon active status is missing or invalid.',
      );
    }

    return Coupon(
      code: code.trim().toUpperCase(),
      type: type,
      value: value.toInt(),
      minCart: minCart.toInt(),
      expiresAt: expiresAt.toDate(),
      active: active,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code.trim().toUpperCase(),
      'type': type,
      'value': value,
      'minCart': minCart,
      'expiresAt': Timestamp.fromDate(expiresAt),
      'active': active,
    };
  }
}
