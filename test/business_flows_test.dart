import 'package:boardgame_shop/config/app_config.dart';
import 'package:boardgame_shop/data/demo_repository.dart';
import 'package:boardgame_shop/models/game.dart';
import 'package:boardgame_shop/models/order.dart' as models;
import 'package:boardgame_shop/models/store.dart';
import 'package:boardgame_shop/services/game_record_service.dart';
import 'package:boardgame_shop/services/game_service.dart';
import 'package:boardgame_shop/services/order_service.dart';
import 'package:boardgame_shop/services/recommendation_service.dart';
import 'package:boardgame_shop/services/store_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    DemoRepository.instance.reset();
  });

  test('session fee uses fixed first two hours and hourly overtime', () {
    final session = Session(
      id: 'session',
      userId: 'user',
      storeId: 'store-1',
      startTime: DateTime.now().subtract(const Duration(hours: 3)),
      endTime: DateTime.now(),
      people: 2,
    );

    expect(
      session.calculateFee(AppConfig.entryFee, AppConfig.hourlyFee),
      closeTo(100, 0.1),
    );
  });

  test('overlapping bookings for the same seat are rejected', () async {
    final service = StoreService();
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final first = Booking(
      id: '',
      userId: 'user-1',
      storeId: 'store-1',
      seatId: 'store-1-seat-0',
      date: tomorrow,
      time: '14:00',
      people: 3,
      durationMinutes: 120,
    );
    await service.createBooking(first);

    final overlap = Booking(
      id: '',
      userId: 'user-2',
      storeId: 'store-1',
      seatId: 'store-1-seat-0',
      date: tomorrow,
      time: '15:00',
      people: 2,
      durationMinutes: 120,
    );
    await expectLater(
      service.createBooking(overlap),
      throwsA(isA<StateError>()),
    );
  });

  test('order creation recalculates price and decrements stock', () async {
    final storeService = StoreService();
    final orderService = OrderService();
    final repo = DemoRepository.instance;
    final session = await storeService.createSession(
      Session(
        id: '',
        userId: AppConfig.demoUserId,
        storeId: 'store-1',
        seatId: 'store-1-seat-0',
        startTime: DateTime.now(),
        people: 2,
      ),
    );
    final beforeStock = repo.products
        .firstWhere((product) => product.id == 'prod-1')
        .stock;

    final order = await orderService.createOrder(
      models.Order(
        id: '',
        userId: AppConfig.demoUserId,
        sessionId: session.id,
        storeId: 'store-1',
        items: [
          models.OrderItem(
            productId: 'prod-1',
            name: '可乐',
            quantity: 2,
            price: 1,
          ),
        ],
      ),
    );

    expect(order.totalPrice, 16);
    expect(
      repo.products.firstWhere((product) => product.id == 'prod-1').stock,
      beforeStock - 2,
    );
  });

  test('game borrow and return update inventory and borrow record', () async {
    final storeService = StoreService();
    final gameService = GameService();
    final session = await storeService.createSession(
      Session(
        id: '',
        userId: AppConfig.demoUserId,
        storeId: 'store-1',
        seatId: 'store-1-seat-0',
        startTime: DateTime.now(),
        people: 2,
      ),
    );
    final before = (await gameService.getGame('game-1'))!.availableCount;

    final borrow = await gameService.borrowGame(
      gameId: 'game-1',
      userId: AppConfig.demoUserId,
      sessionId: session.id,
    );
    expect((await gameService.getGame('game-1'))!.availableCount, before - 1);
    expect(
      await gameService.getActiveBorrows(
        userId: AppConfig.demoUserId,
        sessionId: session.id,
      ),
      hasLength(1),
    );

    await gameService.returnBorrow(borrow.id);
    expect((await gameService.getGame('game-1'))!.availableCount, before);
  });

  test('recommendation ranks an exact fit above a mismatch', () {
    final service = RecommendationService();
    final answers = RecommendationAnswer(
      id: '',
      storeId: 'store-1',
      playerCount: 4,
      gameType: 'strategy',
      duration: 60,
      beginnerLevel: 'mixed',
      stylePreference: 'engine',
    );
    final exact = GameDetail(
      id: 'exact',
      name: 'Exact',
      minPlayers: 2,
      maxPlayers: 4,
      playTime: 60,
      complexity: 2,
      categories: ['strategy'],
      mechanics: ['engine building'],
    );
    final mismatch = GameDetail(
      id: 'mismatch',
      name: 'Mismatch',
      minPlayers: 6,
      maxPlayers: 8,
      playTime: 180,
      complexity: 4.5,
      categories: ['party'],
      mechanics: ['hidden roles'],
    );

    final result = service.recommendGames([mismatch, exact], answers);

    expect(result.first.id, 'exact');
  });

  test('saved game record is visible in personal history', () async {
    final service = GameRecordService();
    await service.createRecord(
      GameRecord(
        id: '',
        ownerId: AppConfig.demoUserId,
        sessionId: 'session-1',
        gameId: 'game-1',
        gameName: '卡坦岛',
        date: DateTime.now(),
        scoringType: 'score',
        scores: [
          PlayerScore(
            userId: AppConfig.demoUserId,
            userName: '我',
            score: 10,
            rank: 1,
          ),
          PlayerScore(userId: 'guest-1', userName: '玩家 2', score: 8, rank: 2),
        ],
      ),
    );

    final records = await service.getUserRecords(AppConfig.demoUserId);
    expect(records, hasLength(1));
    expect(records.first.gameName, '卡坦岛');
  });
}
