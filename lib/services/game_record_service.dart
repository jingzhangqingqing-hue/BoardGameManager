import '../data/demo_repository.dart';
import '../models/game.dart';

class GameRecordService {
  Future<GameRecord> createRecord(GameRecord record) async {
    final repo = DemoRepository.instance..ensureSeeded();
    if (record.scores.isEmpty) {
      throw StateError('请至少添加一位玩家');
    }
    if (record.scores.any((score) => score.userName?.trim().isEmpty ?? true)) {
      throw StateError('请输入所有玩家的名称');
    }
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
    final repo = DemoRepository.instance..ensureSeeded();
    final records =
        repo.gameRecords.where((record) => record.ownerId == userId).toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    return records;
  }

  Future<List<GameRecord>> getSessionRecords(String sessionId) async {
    final repo = DemoRepository.instance..ensureSeeded();
    return repo.gameRecords
        .where((record) => record.sessionId == sessionId)
        .toList();
  }
}
