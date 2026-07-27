import 'package:flutter/material.dart';
import '../../models/game.dart';
import '../../services/game_record_service.dart';

class GameHistoryScreen extends StatelessWidget {
  final String userId;

  const GameHistoryScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('游戏记录')),
      body: FutureBuilder<List<GameRecord>>(
        future: GameRecordService().getUserRecords(userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final records = snapshot.data ?? [];
          if (records.isEmpty) {
            return const Center(child: Text('完成一局游戏后，战绩会出现在这里'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: records.length,
            itemBuilder: (context, index) {
              final record = records[index];
              PlayerScore? myScore;
              for (final score in record.scores) {
                if (score.userId == userId) {
                  myScore = score;
                  break;
                }
              }
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(myScore == null ? '-' : '${myScore.rank}'),
                  ),
                  title: Text(record.gameName ?? '桌游记录'),
                  subtitle: Text(
                    '${record.date.month}/${record.date.day} · '
                    '${record.duration ?? 0} 分钟 · ${record.scores.length} 人',
                  ),
                  trailing: Text(
                    myScore == null ? '' : '${myScore.score} 分',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () => _showRecord(context, record),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showRecord(BuildContext context, GameRecord record) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          shrinkWrap: true,
          children: [
            Text(
              record.gameName ?? '游戏结果',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            ...record.scores.map(
              (score) => ListTile(
                leading: CircleAvatar(child: Text('${score.rank}')),
                title: Text(score.userName ?? '玩家'),
                subtitle: score.details.isEmpty
                    ? null
                    : Text(score.details.values.join(' · ')),
                trailing: Text('${score.score} 分'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
