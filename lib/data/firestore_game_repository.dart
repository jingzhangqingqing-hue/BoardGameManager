import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/game.dart';
import '../services/firebase_backend.dart';

class FirestoreGameRepository {
  FirebaseFirestore get _db => FirebaseBackend.firestore;

  Future<List<Game>> getGames(String storeId) async {
    try {
      final snapshot = await _db
          .collection('games')
          .where('storeId', isEqualTo: storeId)
          .where('status', isEqualTo: 'available')
          .orderBy('name')
          .get();
      return snapshot.docs
          .map((doc) => Game.fromMap(doc.data(), doc.id))
          .toList();
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<Game?> getGame(String gameId) async {
    try {
      final snapshot = await _db.collection('games').doc(gameId).get();
      final data = snapshot.data();
      return data == null ? null : Game.fromMap(data, snapshot.id);
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<Game> addGame(Game game) async {
    try {
      final reference = _db.collection('games').doc();
      await reference.set({
        ...game.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return game.copyWith(id: reference.id);
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<void> updateGame(String gameId, Map<String, dynamic> data) async {
    try {
      await _db.collection('games').doc(gameId).update({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<GameBorrow> borrowGame({
    required String gameId,
    required String sessionId,
  }) async {
    final result = await FirebaseBackend.call('borrowGame', {
      'gameId': gameId,
      'sessionId': sessionId,
    });
    final data = _map(result['borrow'], '借用结果');
    return GameBorrow.fromMap(data, data['id'] as String? ?? '');
  }

  Future<List<GameBorrow>> getActiveBorrows({
    required String userId,
    String? sessionId,
  }) async {
    try {
      Query<Map<String, dynamic>> query = _db
          .collection('game_borrows')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'borrowed');
      if (sessionId != null) {
        query = query.where('sessionId', isEqualTo: sessionId);
      }
      final snapshot = await query.get();
      final borrows = snapshot.docs
          .map((doc) => GameBorrow.fromMap(doc.data(), doc.id))
          .toList();
      borrows.sort((a, b) => b.borrowTime.compareTo(a.borrowTime));
      return borrows;
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<void> returnBorrow(String borrowId) async {
    await FirebaseBackend.call('returnGame', {'borrowId': borrowId});
  }

  Future<void> reportDamage(String gameId, {int count = 1}) async {
    await FirebaseBackend.call('reportGameDamage', {
      'gameId': gameId,
      'count': count,
    });
  }

  Map<String, dynamic> _map(dynamic value, String label) {
    if (value is Map) return Map<String, dynamic>.from(value);
    throw StateError('$label格式不正确');
  }
}
