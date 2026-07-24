import 'package:flutter/foundation.dart';
import '../models/game.dart';
import '../services/game_service.dart';

class GameProvider extends ChangeNotifier {
  final GameService _gameService = GameService();

  List<Game> _games = [];
  bool _isLoading = false;
  String? _error;

  List<Game> get games => _games;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadGames(String storeId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _games = await _gameService.getGames(storeId);
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> borrowGame(String gameId) async {
    try {
      await _gameService.borrowGame(gameId);
      final index = _games.indexWhere((g) => g.id == gameId);
      if (index != -1) {
        final g = _games[index];
        _games[index] = Game(
          id: g.id,
          storeId: g.storeId,
          name: g.name,
          type: g.type,
          totalCount: g.totalCount,
          availableCount: g.availableCount - 1,
          status: g.status,
          bggId: g.bggId,
          jishiId: g.jishiId,
          description: g.description,
          imageUrl: g.imageUrl,
        );
        notifyListeners();
      }
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
