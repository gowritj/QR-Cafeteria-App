import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scandine/data/services/pricing_service.dart';

class OrderRepository {
  OrderRepository(this._firestore);

  final FirebaseFirestore _firestore;

  Future<String> createOrder({
    required String orderId,
    required String tableId,
    required PricingBreakdown pricing,
    required List<Map<String, dynamic>> items,
    required String ownerUid,
    required String paymentMethod,
    String? couponCode,
  }) async {
    final result = await FirebaseFunctions.instance
        .httpsCallable('createOrder')
        .call({
          'id': orderId,
          'tableId': tableId,
          'items': items,
          'couponCode': couponCode,
          'expectedTotal': pricing.total,
        });
    return result.data as String;
  }

  String newId() => _firestore.collection('orders').doc().id;
}

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return OrderRepository(FirebaseFirestore.instance);
});
