import '../config/app_config.dart';
import '../data/demo_repository.dart';
import '../data/firestore_order_repository.dart';
import '../models/order.dart' as models;
import 'firebase_backend.dart';

class OrderService {
  final FirestoreOrderRepository _firebase = FirestoreOrderRepository();

  Future<List<models.Order>> getOrders(String userId) async {
    if (AppConfig.useFirebase) return _firebase.getOrders(userId);
    final repo = DemoRepository.instance..ensureSeeded();
    final orders = repo.orders.where((o) => o.userId == userId).toList();
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  Future<List<models.Order>> getStoreOrders(
    String storeId, {
    String? status,
  }) async {
    if (AppConfig.useFirebase) {
      return _firebase.getStoreOrders(storeId, status: status);
    }
    final repo = DemoRepository.instance..ensureSeeded();
    var list = repo.orders.where((o) => o.storeId == storeId).toList();
    if (status != null) {
      list = list.where((o) => o.status == status).toList();
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<models.Order> createOrder(models.Order order) async {
    if (order.items.isEmpty) {
      throw StateError('请先选择商品');
    }
    if (AppConfig.useFirebase) {
      if (FirebaseBackend.currentUid != order.userId) {
        throw StateError('不能替其他用户创建订单');
      }
      return _firebase.createOrder(order);
    }
    final repo = DemoRepository.instance..ensureSeeded();
    final hasActiveSession =
        order.sessionId != null &&
        repo.sessions.any(
          (session) =>
              session.id == order.sessionId &&
              session.userId == order.userId &&
              session.storeId == order.storeId &&
              session.status == 'active',
        );
    if (!hasActiveSession) {
      throw StateError('请先在该门店签到');
    }

    final productIndexes = <String, int>{};
    double totalPrice = 0;
    for (final item in order.items) {
      if (item.quantity <= 0) {
        throw StateError('商品数量必须大于 0');
      }
      final productIndex = repo.products.indexWhere(
        (product) =>
            product.id == item.productId &&
            product.storeId == order.storeId &&
            product.status == 'available',
      );
      if (productIndex == -1) {
        throw StateError('商品“${item.name}”已下架');
      }
      final product = repo.products[productIndex];
      if (product.stock < item.quantity) {
        throw StateError('商品“${product.name}”库存不足');
      }
      productIndexes[item.productId] = productIndex;
      totalPrice += product.price * item.quantity;
    }

    for (final item in order.items) {
      final productIndex = productIndexes[item.productId]!;
      final product = repo.products[productIndex];
      repo.products[productIndex] = product.copyWith(
        stock: product.stock - item.quantity,
      );
    }

    final id = repo.nextId('order');
    final newOrder = order.copyWith(
      id: id,
      totalPrice: totalPrice,
      status: 'pending',
    );
    repo.orders.add(newOrder);
    return newOrder;
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    if (AppConfig.useFirebase) {
      await _firebase.updateOrderStatus(orderId, status);
      return;
    }
    final repo = DemoRepository.instance..ensureSeeded();
    final index = repo.orders.indexWhere((o) => o.id == orderId);
    if (index == -1) return;
    repo.orders[index] = repo.orders[index].copyWith(status: status);
  }

  Future<List<models.Product>> getProducts(String storeId) async {
    if (AppConfig.useFirebase) return _firebase.getProducts(storeId);
    final repo = DemoRepository.instance..ensureSeeded();
    return repo.products
        .where((p) => p.storeId == storeId && p.status == 'available')
        .toList();
  }
}
