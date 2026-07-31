import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/order.dart' as models;
import '../services/firebase_backend.dart';

class FirestoreOrderRepository {
  FirebaseFirestore get _db => FirebaseBackend.firestore;

  Future<List<models.Order>> getOrders(String userId) async {
    try {
      final snapshot = await _db
          .collection('orders')
          .where('userId', isEqualTo: userId)
          .get();
      final orders = snapshot.docs
          .map((doc) => models.Order.fromMap(doc.data(), doc.id))
          .toList();
      orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return orders;
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<List<models.Order>> getStoreOrders(
    String storeId, {
    String? status,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _db
          .collection('orders')
          .where('storeId', isEqualTo: storeId);
      if (status != null) {
        query = query.where('status', isEqualTo: status);
      }
      final snapshot = await query.get();
      final orders = snapshot.docs
          .map((doc) => models.Order.fromMap(doc.data(), doc.id))
          .toList();
      orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return orders;
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<models.Order> createOrder(models.Order order) async {
    final result = await FirebaseBackend.call('createOrder', {
      'storeId': order.storeId,
      'sessionId': order.sessionId,
      'items': order.items
          .map(
            (item) => {'productId': item.productId, 'quantity': item.quantity},
          )
          .toList(),
    });
    final data = _map(result['order'], '订单结果');
    return models.Order.fromMap(data, data['id'] as String? ?? '');
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    try {
      await _db.collection('orders').doc(orderId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<List<models.Product>> getProducts(String storeId) async {
    try {
      final snapshot = await _db
          .collection('products')
          .where('storeId', isEqualTo: storeId)
          .where('status', isEqualTo: 'available')
          .get();
      final products = snapshot.docs
          .map((doc) => models.Product.fromMap(doc.data(), doc.id))
          .toList();
      products.sort((a, b) => a.name.compareTo(b.name));
      return products;
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Map<String, dynamic> _map(dynamic value, String label) {
    if (value is Map) return Map<String, dynamic>.from(value);
    throw StateError('$label格式不正确');
  }
}
