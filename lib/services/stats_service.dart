import '../data/demo_repository.dart';

class StoreStats {
  final double revenue;
  final int visitors;
  final int orderCount;
  final int borrowCount;
  final List<DailyRevenue> dailyRevenue;
  final List<PopularGameStat> popularGames;

  const StoreStats({
    required this.revenue,
    required this.visitors,
    required this.orderCount,
    required this.borrowCount,
    required this.dailyRevenue,
    required this.popularGames,
  });
}

class DailyRevenue {
  final DateTime date;
  final double amount;

  const DailyRevenue({required this.date, required this.amount});
}

class PopularGameStat {
  final String name;
  final int count;

  const PopularGameStat({required this.name, required this.count});
}

class StatsService {
  Future<StoreStats> getStoreStats(String storeId) async {
    final repo = DemoRepository.instance..ensureSeeded();
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final tomorrow = todayStart.add(const Duration(days: 1));

    final todaySessions = repo.sessions.where(
      (session) =>
          session.storeId == storeId &&
          !session.startTime.isBefore(todayStart) &&
          session.startTime.isBefore(tomorrow),
    );
    final todayOrders = repo.orders.where(
      (order) =>
          order.storeId == storeId &&
          !order.createdAt.isBefore(todayStart) &&
          order.createdAt.isBefore(tomorrow) &&
          order.status != 'cancelled',
    );
    final storeGameIds = repo.games
        .where((game) => game.storeId == storeId)
        .map((game) => game.id)
        .toSet();
    final todayBorrows = repo.gameBorrows.where(
      (borrow) =>
          storeGameIds.contains(borrow.gameId) &&
          !borrow.borrowTime.isBefore(todayStart) &&
          borrow.borrowTime.isBefore(tomorrow),
    );

    final dailyRevenue = List.generate(7, (index) {
      final date = todayStart.subtract(Duration(days: 6 - index));
      final end = date.add(const Duration(days: 1));
      final sessionRevenue = repo.sessions
          .where(
            (session) =>
                session.storeId == storeId &&
                session.status == 'completed' &&
                !session.startTime.isBefore(date) &&
                session.startTime.isBefore(end),
          )
          .fold<double>(0, (sum, session) => sum + session.fee);
      final orderRevenue = repo.orders
          .where(
            (order) =>
                order.storeId == storeId &&
                order.status != 'cancelled' &&
                !order.createdAt.isBefore(date) &&
                order.createdAt.isBefore(end),
          )
          .fold<double>(0, (sum, order) => sum + order.totalPrice);
      return DailyRevenue(date: date, amount: sessionRevenue + orderRevenue);
    });

    final borrowCounts = <String, int>{};
    for (final borrow in repo.gameBorrows) {
      if (storeGameIds.contains(borrow.gameId)) {
        borrowCounts.update(
          borrow.gameId,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
      }
    }
    final popularGames =
        repo.games
            .where((game) => game.storeId == storeId)
            .map(
              (game) => PopularGameStat(
                name: game.name,
                count: borrowCounts[game.id] ?? 0,
              ),
            )
            .toList()
          ..sort((a, b) => b.count.compareTo(a.count));

    return StoreStats(
      revenue: dailyRevenue.last.amount,
      visitors: todaySessions.fold<int>(
        0,
        (sum, session) => sum + session.people,
      ),
      orderCount: todayOrders.length,
      borrowCount: todayBorrows.length,
      dailyRevenue: dailyRevenue,
      popularGames: popularGames.take(5).toList(),
    );
  }
}
