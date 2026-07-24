import '../data/demo_repository.dart';
import '../models/order.dart' as models;

/// Order operations — demo backend only until Firebase is configured.
class OrderService {
  Future<List<models.Order>> getOrders(String userId) async {
    final repo = DemoRepository.instance..ensureSeeded();
    return repo.orders.where((o) => o.oderId == userId).toList();
  }

  Future<List<models.Order>> getStoreOrders(String storeId, {String? status}) async {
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
    final id = repo.nextId('order');
    final newOrder = models.Order(
      id: id,
      oderId: order.oderId,
      sessionId: order.sessionId,
      storeId: order.storeId,
      items: order.items,
      totalPrice: order.totalPrice,
      status: order.status,
      createdAt: order.createdAt,
    );
    repo.orders.add(newOrder);
    return newOrder;
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    final repo = DemoRepository.instance..ensureSeeded();
    final index = repo.orders.indexWhere((o) => o.id == orderId);
    if (index == -1) return;
    final old = repo.orders[index];
    repo.orders[index] = models.Order(
      id: old.id,
      oderId: old.oderId,
      sessionId: old.sessionId,
      storeId: old.storeId,
      items: old.items,
      totalPrice: old.totalPrice,
      status: status,
      createdAt: old.createdAt,
    );
  }

  Future<List<models.Product>> getProducts(String storeId) async {
    final repo = DemoRepository.instance..ensureSeeded();
    return repo.products
        .where((p) => p.storeId == storeId && p.status == 'available')
        .toList();
  }
}
