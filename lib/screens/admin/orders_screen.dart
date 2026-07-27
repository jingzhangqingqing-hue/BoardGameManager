import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/order.dart' as models;
import '../../providers/store_provider.dart';
import '../../services/order_service.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final OrderService _orderService = OrderService();
  List<models.Order> _orders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    final storeId = Provider.of<StoreProvider>(
      context,
      listen: false,
    ).currentStore?.id;
    if (storeId == null) {
      setState(() {
        _loading = false;
        _orders = [];
      });
      return;
    }
    final orders = await _orderService.getStoreOrders(storeId);
    if (mounted) {
      setState(() {
        _orders = orders;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('订单管理'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: '待处理'),
            Tab(text: '进行中'),
            Tab(text: '已完成'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildOrderList('pending'),
                _buildOrderList('processing'),
                _buildOrderList('completed'),
              ],
            ),
    );
  }

  Widget _buildOrderList(String status) {
    final filtered = _orders.where((o) => o.status == status).toList();
    if (filtered.isEmpty) {
      return const Center(child: Text('暂无订单'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final order = filtered[index];
        final itemsText = order.items
            .map((i) => '${i.name}×${i.quantity}')
            .join(' ');
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            title: Text('订单 #${order.id.substring(order.id.length - 6)}'),
            subtitle: Text(
              '$itemsText\n¥${order.totalPrice.toStringAsFixed(0)}',
            ),
            isThreeLine: true,
            trailing: status == 'pending'
                ? ElevatedButton(
                    onPressed: () async {
                      await _orderService.updateOrderStatus(
                        order.id,
                        'processing',
                      );
                      await _loadOrders();
                    },
                    child: const Text('处理'),
                  )
                : status == 'processing'
                ? TextButton(
                    onPressed: () async {
                      await _orderService.updateOrderStatus(
                        order.id,
                        'completed',
                      );
                      await _loadOrders();
                    },
                    child: const Text('完成'),
                  )
                : const Icon(Icons.check, color: AppTheme.successColor),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}
