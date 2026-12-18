import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scandine/data/models/coupon.dart';
import 'package:scandine/data/services/pricing_service.dart';

class CouponRepository {
  CouponRepository(this._firestore);

  final FirebaseFirestore _firestore;

  Future<Coupon?> findByCode(String code) async {
    final normalizedCode = code.trim().toUpperCase();
    if (normalizedCode.isEmpty) return null;

    final result = await _firestore
        .collection('coupons')
        .where('code', isEqualTo: normalizedCode)
        .limit(1)
        .get();
    if (result.docs.isEmpty) return null;

    return Coupon.fromMap(result.docs.first.data());
  }

  Future<void> save(Coupon coupon) async {
    await _firestore
        .collection('coupons')
        .doc(coupon.code.toUpperCase())
        .set(coupon.toMap());
  }

  Future<PricingConfig> getPricingConfig() async {
    final snapshot = await _firestore.doc('config/pricing').get();
    if (!snapshot.exists) return PricingConfig.defaults;

    final data = snapshot.data();
    if (data == null) return PricingConfig.defaults;
    return PricingConfig.fromMap(data);
  }
}

final couponRepositoryProvider = Provider<CouponRepository>((ref) {
  return CouponRepository(FirebaseFirestore.instance);
});
