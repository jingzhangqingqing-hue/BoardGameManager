import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../models/order.dart' as models;
import '../../services/order_service.dart';

class CartScreen extends StatefulWidget {
  final String sessionId;
  final String storeId;
  final String userId;

  const CartScreen({
    super.key,
    required this.sessionId,
    required this.storeId,
    required this.userId,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final OrderService _orderService = OrderService();
  final Map<String, int> _quantities = {};
  List<models.Product> _products = [];
  bool _loading = true;
  bool _submitting = false;

  int get _totalQuantity =>
      _quantities.values.fold(0, (total, quantity) => total + quantity);

  double get _totalPrice => _products.fold(0, (total, product) {
    return total + product.price * (_quantities[product.id] ?? 0);
  });

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    final products = await _orderService.getProducts(widget.storeId);
    if (!mounted) return;
    setState(() {
      _products = products;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('门店点单')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty
          ? const Center(child: Text('该门店暂无可售商品'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _products.length,
              itemBuilder: (context, index) {
                return _buildProduct(_products[index]);
              },
            ),
      bottomNavigationBar: _loading || _products.isEmpty
          ? null
          : _buildBottomBar(),
    );
  }

  Widget _buildProduct(models.Product product) {
    final quantity = _quantities[product.id] ?? 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                product.category == '饮料'
                    ? Icons.local_drink_outlined
                    : Icons.fastfood_outlined,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '¥${product.price.toStringAsFixed(0)} · 库存 ${product.stock}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: '减少',
              onPressed: quantity > 0
                  ? () => setState(() {
                      _quantities[product.id] = quantity - 1;
                    })
                  : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
            SizedBox(
              width: 24,
              child: Text('$quantity', textAlign: TextAlign.center),
            ),
            IconButton(
              tooltip: '增加',
              onPressed: quantity < product.stock
                  ? () => setState(() {
                      _quantities[product.id] = quantity + 1;
                    })
                  : null,
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '已选 $_totalQuantity 件',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  Text(
                    '¥${_totalPrice.toStringAsFixed(1)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: _totalQuantity == 0 || _submitting ? null : _checkout,
              icon: _submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.receipt_long),
              label: const Text('提交订单'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _checkout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认订单'),
        content: Text(
          '共 $_totalQuantity 件商品\n'
          '合计：¥${_totalPrice.toStringAsFixed(1)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确认下单'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _submitting = true);
    try {
      final items = _products
          .where((product) => (_quantities[product.id] ?? 0) > 0)
          .map(
            (product) => models.OrderItem(
              productId: product.id,
              name: product.name,
              quantity: _quantities[product.id]!,
              price: product.price,
            ),
          )
          .toList();
      await _orderService.createOrder(
        models.Order(
          id: '',
          userId: widget.userId,
          sessionId: widget.sessionId,
          storeId: widget.storeId,
          items: items,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('订单已提交，等待门店处理')));
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error'.replaceFirst('Bad state: ', ''))),
      );
    }
  }
}
