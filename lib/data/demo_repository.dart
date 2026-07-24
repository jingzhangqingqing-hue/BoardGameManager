import '../models/game.dart';
import '../models/order.dart' as models;
import '../models/store.dart';
import '../models/user.dart' as models;

/// In-memory backend for demo / offline development without Firebase.
class DemoRepository {
  DemoRepository._();
  static final DemoRepository instance = DemoRepository._();

  final List<Store> stores = [];
  final List<Seat> seats = [];
  final List<Session> sessions = [];
  final List<Booking> bookings = [];
  final List<Game> games = [];
  final List<models.Order> orders = [];
  final List<models.Product> products = [];
  models.User? currentUser;

  bool _seeded = false;

  void ensureSeeded() {
    if (_seeded) return;
    _seeded = true;
    _seed();
  }

  void _seed() {
    stores.addAll([
      Store(
        id: 'store-1',
        name: '桌游星球·静安店',
        address: '上海市静安区南京西路 1234 号',
        phone: '021-12345678',
        hours: '10:00 - 22:00',
      ),
      Store(
        id: 'store-2',
        name: '桌游星球·徐汇店',
        address: '上海市徐汇区漕溪北路 567 号',
        phone: '021-87654321',
        hours: '11:00 - 23:00',
      ),
    ]);

    final seatNames = ['A1', 'A2', 'A3', 'B1', 'B2', 'B3'];
    final seatStatuses = [
      'available',
      'occupied',
      'available',
      'booked',
      'available',
      'available',
    ];
    for (final store in stores) {
      for (var i = 0; i < seatNames.length; i++) {
        seats.add(Seat(
          id: '${store.id}-seat-$i',
          storeId: store.id,
          name: seatNames[i],
          capacity: 4,
          status: seatStatuses[i],
        ));
      }
    }

    games.addAll([
      Game(
        id: 'game-1',
        storeId: 'store-1',
        name: '卡坦岛',
        type: '策略',
        totalCount: 5,
        availableCount: 3,
        bggId: '13',
        description: '经典资源交易建设类桌游',
      ),
      Game(
        id: 'game-2',
        storeId: 'store-1',
        name: '德国心脏病',
        type: '休闲',
        totalCount: 8,
        availableCount: 6,
        description: '快节奏反应类卡牌游戏',
      ),
      Game(
        id: 'game-3',
        storeId: 'store-1',
        name: '狼人杀',
        type: '派对',
        totalCount: 3,
        availableCount: 2,
      ),
      Game(
        id: 'game-4',
        storeId: 'store-1',
        name: '璀璨宝石',
        type: '策略',
        totalCount: 4,
        availableCount: 4,
        bggId: '148228',
      ),
      Game(
        id: 'game-5',
        storeId: 'store-1',
        name: 'UNO',
        type: '休闲',
        totalCount: 10,
        availableCount: 7,
      ),
      Game(
        id: 'game-6',
        storeId: 'store-2',
        name: '阿瓦隆',
        type: '派对',
        totalCount: 4,
        availableCount: 3,
      ),
      Game(
        id: 'game-7',
        storeId: 'store-2',
        name: '瘟疫危机',
        type: '策略',
        totalCount: 2,
        availableCount: 1,
        bggId: '30549',
      ),
    ]);

    products.addAll([
      models.Product(
        id: 'prod-1',
        storeId: 'store-1',
        name: '可乐',
        category: '饮料',
        price: 8,
      ),
      models.Product(
        id: 'prod-2',
        storeId: 'store-1',
        name: '雪碧',
        category: '饮料',
        price: 8,
      ),
      models.Product(
        id: 'prod-3',
        storeId: 'store-1',
        name: '薯片',
        category: '零食',
        price: 15,
      ),
      models.Product(
        id: 'prod-4',
        storeId: 'store-1',
        name: '爆米花',
        category: '零食',
        price: 20,
      ),
    ]);

    sessions.add(Session(
      id: 'session-demo-1',
      userId: 'user-other',
      storeId: 'store-1',
      seatId: 'store-1-seat-1',
      startTime: DateTime.now().subtract(const Duration(minutes: 45)),
      people: 3,
      status: 'active',
    ));

    orders.add(models.Order(
      id: 'order-1',
      oderId: 'user-other',
      storeId: 'store-1',
      sessionId: 'session-demo-1',
      items: [
        models.OrderItem(
          productId: 'prod-1',
          name: '可乐',
          quantity: 2,
          price: 8,
        ),
      ],
      totalPrice: 16,
      status: 'pending',
      createdAt: DateTime.now().subtract(const Duration(minutes: 10)),
    ));

    currentUser = models.User(
      id: 'demo-user-001',
      phone: '13800000000',
      name: '演示用户',
      memberLevel: 'normal',
    );
  }

  String nextId(String prefix) =>
      '$prefix-${DateTime.now().millisecondsSinceEpoch}';
}
