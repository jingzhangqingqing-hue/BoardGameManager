class Order {
  final String id;
  final String oderId;
  final String? sessionId;
  final String storeId;
  final List<OrderItem> items;
  final double totalPrice;
  final String status;
  final DateTime createdAt;

  Order({
    required this.id,
    required this.oderId,
    this.sessionId,
    required this.storeId,
    this.items = const [],
    this.totalPrice = 0,
    this.status = 'pending',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory Order.fromMap(Map<String, dynamic> map, String id) {
    return Order(
      id: id,
      oderId: map['userId'] ?? '',
      sessionId: map['sessionId'],
      storeId: map['storeId'] ?? '',
      items: (map['items'] as List<dynamic>?)
              ?.map((e) => OrderItem.fromMap(e))
              .toList() ??
          [],
      totalPrice: (map['totalPrice'] ?? 0).toDouble(),
      status: map['status'] ?? 'pending',
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': oderId,
      'sessionId': sessionId,
      'storeId': storeId,
      'items': items.map((e) => e.toMap()).toList(),
      'totalPrice': totalPrice,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

class OrderItem {
  final String productId;
  final String name;
  final int quantity;
  final double price;

  OrderItem({
    required this.productId,
    required this.name,
    required this.quantity,
    required this.price,
  });

  double get subtotal => quantity * price;

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      productId: map['productId'] ?? '',
      name: map['name'] ?? '',
      quantity: map['quantity'] ?? 1,
      price: (map['price'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'name': name,
      'quantity': quantity,
      'price': price,
    };
  }
}

class Product {
  final String id;
  final String storeId;
  final String name;
  final String category;
  final double price;
  final String? description;
  final String? imageUrl;
  final int stock;
  final String status;

  Product({
    required this.id,
    required this.storeId,
    required this.name,
    this.category = 'drinks',
    required this.price,
    this.description,
    this.imageUrl,
    this.stock = 0,
    this.status = 'available',
  });

  factory Product.fromMap(Map<String, dynamic> map, String id) {
    return Product(
      id: id,
      storeId: map['storeId'] ?? '',
      name: map['name'] ?? '',
      category: map['category'] ?? 'drinks',
      price: (map['price'] ?? 0).toDouble(),
      description: map['description'],
      imageUrl: map['imageUrl'],
      stock: map['stock'] ?? 0,
      status: map['status'] ?? 'available',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'storeId': storeId,
      'name': name,
      'category': category,
      'price': price,
      'description': description,
      'imageUrl': imageUrl,
      'stock': stock,
      'status': status,
    };
  }
}