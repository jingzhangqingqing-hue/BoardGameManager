import '../config/app_config.dart';
import '../data/demo_repository.dart';
import '../data/firestore_game_repository.dart';
import '../models/game.dart';
import 'firebase_backend.dart';

class GameService {
  final FirestoreGameRepository _firebase = FirestoreGameRepository();

  Future<List<Game>> getGames(String storeId) async {
    if (AppConfig.useFirebase) return _firebase.getGames(storeId);
    final repo = DemoRepository.instance..ensureSeeded();
    return repo.games
        .where((g) => g.storeId == storeId && g.status == 'available')
        .toList();
  }

  Future<Game?> getGame(String gameId) async {
    if (AppConfig.useFirebase) return _firebase.getGame(gameId);
    final repo = DemoRepository.instance..ensureSeeded();
    try {
      return repo.games.firstWhere((g) => g.id == gameId);
    } catch (_) {
      return null;
    }
  }

  Future<Game> addGame(Game game) async {
    if (game.name.trim().isEmpty) {
      throw StateError('请输入游戏名称');
    }
    if (game.totalCount < 0 ||
        game.availableCount < 0 ||
        game.availableCount > game.totalCount) {
      throw StateError('库存数量不正确');
    }
    if (AppConfig.useFirebase) return _firebase.addGame(game);
    final repo = DemoRepository.instance..ensureSeeded();
    final id = repo.nextId('game');
    final newGame = game.copyWith(id: id);
    repo.games.add(newGame);
    return newGame;
  }

  Future<void> updateGame(String gameId, Map<String, dynamic> data) async {
    if (AppConfig.useFirebase) {
      final old = await _firebase.getGame(gameId);
      if (old == null) throw StateError('游戏不存在');
      final totalCount = data['totalCount'] as int? ?? old.totalCount;
      final availableCount =
          data['availableCount'] as int? ?? old.availableCount;
      if (totalCount < 0 || availableCount < 0 || availableCount > totalCount) {
        throw StateError('库存数量不正确');
      }
      final normalized = Map<String, dynamic>.from(data);
      final scoringTypes = normalized['scoringTypes'];
      if (scoringTypes is List<ScoringType>) {
        normalized['scoringTypes'] = scoringTypes
            .map((item) => item.toMap())
            .toList();
      }
      await _firebase.updateGame(gameId, normalized);
      return;
    }
    final repo = DemoRepository.instance..ensureSeeded();
    final index = repo.games.indexWhere((g) => g.id == gameId);
    if (index == -1) {
      throw StateError('游戏不存在');
    }
    final old = repo.games[index];
    final totalCount = data['totalCount'] as int? ?? old.totalCount;
    final availableCount = data['availableCount'] as int? ?? old.availableCount;
    if (totalCount < 0 || availableCount < 0 || availableCount > totalCount) {
      throw StateError('库存数量不正确');
    }
    repo.games[index] = old.copyWith(
      name: data['name'] as String?,
      type: data['type'] as String?,
      totalCount: totalCount,
      availableCount: availableCount,
      status: data['status'] as String?,
      bggId: data['bggId'] as String?,
      jishiId: data['jishiId'] as String?,
      description: data['description'] as String?,
      imageUrl: data['imageUrl'] as String?,
      minPlayers: data['minPlayers'] as int?,
      maxPlayers: data['maxPlayers'] as int?,
      playTime: data['playTime'] as int?,
      complexity: (data['complexity'] as num?)?.toDouble(),
      categories: (data['categories'] as List?)?.cast<String>(),
      mechanics: (data['mechanics'] as List?)?.cast<String>(),
      scoringTypes: (data['scoringTypes'] as List?)?.cast<ScoringType>(),
    );
  }

  Future<void> deleteGame(String gameId) async {
    await updateGame(gameId, {'status': 'deleted'});
  }

  Future<GameBorrow> borrowGame({
    required String gameId,
    required String userId,
    required String sessionId,
  }) async {
    if (AppConfig.useFirebase) {
      if (FirebaseBackend.currentUid != userId) {
        throw StateError('不能替其他用户借用游戏');
      }
      return _firebase.borrowGame(gameId: gameId, sessionId: sessionId);
    }
    final repo = DemoRepository.instance..ensureSeeded();
    final gameIndex = repo.games.indexWhere((game) => game.id == gameId);
    if (gameIndex == -1) {
      throw StateError('游戏不存在');
    }
    final game = repo.games[gameIndex];
    if (game.status != 'available' || game.availableCount <= 0) {
      throw StateError('《${game.name}》当前没有可借库存');
    }
    final sessionExists = repo.sessions.any(
      (session) =>
          session.id == sessionId &&
          session.userId == userId &&
          session.storeId == game.storeId &&
          session.status == 'active',
    );
    if (!sessionExists) {
      throw StateError('请先在该门店签到');
    }
    final alreadyBorrowed = repo.gameBorrows.any(
      (borrow) =>
          borrow.userId == userId &&
          borrow.gameId == gameId &&
          borrow.sessionId == sessionId &&
          borrow.status == 'borrowed',
    );
    if (alreadyBorrowed) {
      throw StateError('本局已借用该游戏');
    }

    final borrow = GameBorrow(
      id: repo.nextId('borrow'),
      userId: userId,
      storeId: game.storeId,
      gameId: gameId,
      gameName: game.name,
      sessionId: sessionId,
      borrowTime: DateTime.now(),
    );
    repo.games[gameIndex] = game.copyWith(
      availableCount: game.availableCount - 1,
    );
    repo.gameBorrows.add(borrow);
    return borrow;
  }

  Future<List<GameBorrow>> getActiveBorrows({
    required String userId,
    String? sessionId,
  }) async {
    if (AppConfig.useFirebase) {
      return _firebase.getActiveBorrows(userId: userId, sessionId: sessionId);
    }
    final repo = DemoRepository.instance..ensureSeeded();
    final borrows =
        repo.gameBorrows
            .where(
              (borrow) =>
                  borrow.userId == userId &&
                  borrow.status == 'borrowed' &&
                  (sessionId == null || borrow.sessionId == sessionId),
            )
            .toList()
          ..sort((a, b) => b.borrowTime.compareTo(a.borrowTime));
    return borrows;
  }

  Future<void> returnBorrow(String borrowId) async {
    if (AppConfig.useFirebase) {
      await _firebase.returnBorrow(borrowId);
      return;
    }
    final repo = DemoRepository.instance..ensureSeeded();
    final borrowIndex = repo.gameBorrows.indexWhere(
      (borrow) => borrow.id == borrowId,
    );
    if (borrowIndex == -1) {
      throw StateError('借用记录不存在');
    }
    final borrow = repo.gameBorrows[borrowIndex];
    if (borrow.status != 'borrowed') {
      return;
    }
    final gameIndex = repo.games.indexWhere((game) => game.id == borrow.gameId);
    if (gameIndex == -1) {
      throw StateError('游戏不存在');
    }
    final game = repo.games[gameIndex];
    repo.games[gameIndex] = game.copyWith(
      availableCount: (game.availableCount + 1)
          .clamp(0, game.totalCount)
          .toInt(),
    );
    repo.gameBorrows[borrowIndex] = borrow.copyWith(
      returnTime: DateTime.now(),
      status: 'returned',
    );
  }

  Future<void> reportDamage(String gameId, {int count = 1}) async {
    if (AppConfig.useFirebase) {
      await _firebase.reportDamage(gameId, count: count);
      return;
    }
    final game = await getGame(gameId);
    if (game == null) {
      throw StateError('游戏不存在');
    }
    if (count <= 0 || count > game.totalCount) {
      throw StateError('报损数量不正确');
    }
    final borrowedCount = game.totalCount - game.availableCount;
    final newTotal = game.totalCount - count;
    final newAvailable = (newTotal - borrowedCount).clamp(0, newTotal).toInt();
    await updateGame(gameId, {
      'totalCount': newTotal,
      'availableCount': newAvailable,
      if (newTotal == 0) 'status': 'archived',
    });
  }
}
