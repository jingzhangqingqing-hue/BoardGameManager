import '../data/demo_repository.dart';
import '../models/order.dart' as models;

/// Order operations — demo backend only until Firebase is configured.
class OrderService {
  Future<List<models.Order>> getOrders(String userId) async {
    final repo = DemoRepository.instance..ensureSeeded();
    final orders = repo.orders.where((o) => o.userId == userId).toList();
    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  Future<List<models.Order>> getStoreOrders(
    String storeId, {
    String? status,
  }) async {
    final repo = DemoRepository.instance..ensureSeeded();
    var list = repo.orders.where((o) => o.storeId == storeId).toList();
    if (status != null) {
      list = list.where((o) => o.status == status).toList();
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<models.Order> createOrder(models.Order order) async {
    final repo = DemoRepository.instance..ensureSeeded();
    if (order.items.isEmpty) {
      throw StateError('请先选择商品');
    }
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
    final repo = DemoRepository.instance..ensureSeeded();
    final index = repo.orders.indexWhere((o) => o.id == orderId);
    if (index == -1) return;
    repo.orders[index] = repo.orders[index].copyWith(status: status);
  }

  Future<List<models.Product>> getProducts(String storeId) async {
    final repo = DemoRepository.instance..ensureSeeded();
    return repo.products
        .where((p) => p.storeId == storeId && p.status == 'available')
        .toList();
  }
}
