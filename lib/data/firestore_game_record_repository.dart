import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/game.dart';
import '../services/firebase_backend.dart';

class FirestoreGameRecordRepository {
  FirebaseFirestore get _db => FirebaseBackend.firestore;

  Future<GameRecord> createRecord(GameRecord record) async {
    try {
      final reference = _db.collection('game_records').doc();
      await reference.set({
        ...record.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return GameRecord(
        id: reference.id,
        ownerId: record.ownerId,
        sessionId: record.sessionId,
        gameId: record.gameId,
        gameName: record.gameName,
        date: record.date,
        duration: record.duration,
        scoringType: record.scoringType,
        scores: record.scores,
      );
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<List<GameRecord>> getUserRecords(String userId) async {
    try {
      final snapshot = await _db
          .collection('game_records')
          .where('ownerId', isEqualTo: userId)
          .get();
      final records = snapshot.docs
          .map((doc) => GameRecord.fromMap(doc.data(), doc.id))
          .toList();
      records.sort((a, b) => b.date.compareTo(a.date));
      return records;
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<List<GameRecord>> getSessionRecords(String sessionId) async {
    try {
      final snapshot = await _db
          .collection('game_records')
          .where('sessionId', isEqualTo: sessionId)
          .get();
      return snapshot.docs
          .map((doc) => GameRecord.fromMap(doc.data(), doc.id))
          .toList();
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }
}
