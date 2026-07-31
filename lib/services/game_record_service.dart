import '../config/app_config.dart';
import '../data/demo_repository.dart';
import '../data/firestore_game_record_repository.dart';
import '../models/game.dart';
import 'firebase_backend.dart';

class GameRecordService {
  final FirestoreGameRecordRepository _firebase =
      FirestoreGameRecordRepository();

  Future<GameRecord> createRecord(GameRecord record) async {
    if (record.scores.isEmpty) {
      throw StateError('请至少添加一位玩家');
    }
    if (record.scores.any((score) => score.userName?.trim().isEmpty ?? true)) {
      throw StateError('请输入所有玩家的名称');
    }
    if (AppConfig.useFirebase) {
      if (FirebaseBackend.currentUid != record.ownerId) {
        throw StateError('不能替其他用户保存战绩');
      }
      return _firebase.createRecord(record);
    }
    final repo = DemoRepository.instance..ensureSeeded();
    final saved = GameRecord(
      id: repo.nextId('record'),
      ownerId: record.ownerId,
      sessionId: record.sessionId,
      gameId: record.gameId,
      gameName: record.gameName,
      date: record.date,
      duration: record.duration,
      scoringType: record.scoringType,
      scores: record.scores,
    );
    repo.gameRecords.add(saved);
    return saved;
  }

  Future<List<GameRecord>> getUserRecords(String userId) async {
    if (AppConfig.useFirebase) return _firebase.getUserRecords(userId);
    final repo = DemoRepository.instance..ensureSeeded();
    final records =
        repo.gameRecords.where((record) => record.ownerId == userId).toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    return records;
  }

  Future<List<GameRecord>> getSessionRecords(String sessionId) async {
    if (AppConfig.useFirebase) {
      return _firebase.getSessionRecords(sessionId);
    }
    final repo = DemoRepository.instance..ensureSeeded();
    return repo.gameRecords
        .where((record) => record.sessionId == sessionId)
        .toList();
  }
}
