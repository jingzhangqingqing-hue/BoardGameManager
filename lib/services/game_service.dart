import '../data/demo_repository.dart';
import '../models/game.dart';

/// Game operations — demo backend only until Firebase is configured.
class GameService {
  Future<List<Game>> getGames(String storeId) async {
    final repo = DemoRepository.instance..ensureSeeded();
    return repo.games
        .where((g) => g.storeId == storeId && g.status == 'available')
        .toList();
  }

  Future<Game?> getGame(String gameId) async {
    final repo = DemoRepository.instance..ensureSeeded();
    try {
      return repo.games.firstWhere((g) => g.id == gameId);
    } catch (_) {
      return null;
    }
  }

  Future<Game> addGame(Game game) async {
    final repo = DemoRepository.instance..ensureSeeded();
    final id = repo.nextId('game');
    final newGame = Game(
      id: id,
      storeId: game.storeId,
      name: game.name,
      type: game.type,
      totalCount: game.totalCount,
      availableCount: game.availableCount,
      status: game.status,
      bggId: game.bggId,
      jishiId: game.jishiId,
      description: game.description,
      imageUrl: game.imageUrl,
    );
    repo.games.add(newGame);
    return newGame;
  }

  Future<void> updateGame(String gameId, Map<String, dynamic> data) async {
    final repo = DemoRepository.instance..ensureSeeded();
    final index = repo.games.indexWhere((g) => g.id == gameId);
    if (index == -1) return;
    final old = repo.games[index];
    repo.games[index] = Game(
      id: old.id,
      storeId: old.storeId,
      name: data['name'] as String? ?? old.name,
      type: data['type'] as String? ?? old.type,
      totalCount: data['totalCount'] as int? ?? old.totalCount,
      availableCount: data['availableCount'] as int? ?? old.availableCount,
      status: data['status'] as String? ?? old.status,
      bggId: old.bggId,
      jishiId: old.jishiId,
      description: old.description,
      imageUrl: old.imageUrl,
    );
  }

  Future<void> deleteGame(String gameId) async {
    await updateGame(gameId, {'status': 'deleted'});
  }

  Future<void> borrowGame(String gameId) async {
    final game = await getGame(gameId);
    if (game == null || game.availableCount <= 0) return;
    await updateGame(gameId, {'availableCount': game.availableCount - 1});
  }

  Future<void> returnGame(String gameId) async {
    final game = await getGame(gameId);
    if (game == null) return;
    final count = game.availableCount + 1;
    await updateGame(gameId, {
      'availableCount': count > game.totalCount ? game.totalCount : count,
    });
  }
}
