import 'package:flutter/foundation.dart';
import '../models/game.dart';
import '../services/game_service.dart';

class GameProvider extends ChangeNotifier {
  final GameService _gameService = GameService();

  List<Game> _games = [];
  List<GameBorrow> _activeBorrows = [];
  bool _isLoading = false;
  String? _error;

  List<Game> get games => _games;
  List<GameBorrow> get activeBorrows => _activeBorrows;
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

  Future<bool> borrowGame({
    required String gameId,
    required String userId,
    required String sessionId,
  }) async {
    try {
      _error = null;
      final borrow = await _gameService.borrowGame(
        gameId: gameId,
        userId: userId,
        sessionId: sessionId,
      );
      _activeBorrows.insert(0, borrow);
      final index = _games.indexWhere((game) => game.id == gameId);
      if (index != -1) {
        final game = _games[index];
        _games[index] = game.copyWith(availableCount: game.availableCount - 1);
      }
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> loadActiveBorrows({
    required String userId,
    String? sessionId,
  }) async {
    try {
      _activeBorrows = await _gameService.getActiveBorrows(
        userId: userId,
        sessionId: sessionId,
      );
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<bool> returnBorrow(String borrowId) async {
    try {
      _error = null;
      final borrow = _activeBorrows.firstWhere((item) => item.id == borrowId);
      await _gameService.returnBorrow(borrowId);
      _activeBorrows.removeWhere((item) => item.id == borrowId);
      final gameIndex = _games.indexWhere((game) => game.id == borrow.gameId);
      if (gameIndex != -1) {
        final game = _games[gameIndex];
        _games[gameIndex] = game.copyWith(
          availableCount: (game.availableCount + 1)
              .clamp(0, game.totalCount)
              .toInt(),
        );
      }
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<Game?> addGame(Game game) async {
    try {
      _error = null;
      final saved = await _gameService.addGame(game);
      _games.add(saved);
      notifyListeners();
      return saved;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<bool> updateGame(String gameId, Map<String, dynamic> data) async {
    try {
      _error = null;
      await _gameService.updateGame(gameId, data);
      final updated = await _gameService.getGame(gameId);
      final index = _games.indexWhere((game) => game.id == gameId);
      if (updated != null && index != -1) {
        if (updated.status == 'available') {
          _games[index] = updated;
        } else {
          _games.removeAt(index);
        }
      }
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> reportDamage(String gameId) async {
    try {
      _error = null;
      await _gameService.reportDamage(gameId);
      final game = await _gameService.getGame(gameId);
      final index = _games.indexWhere((item) => item.id == gameId);
      if (index != -1 && game != null) {
        if (game.status == 'available') {
          _games[index] = game;
        } else {
          _games.removeAt(index);
        }
      }
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
