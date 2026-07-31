import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/game.dart';
import '../../providers/game_provider.dart';
import '../../providers/store_provider.dart';

class GamesAdminScreen extends StatelessWidget {
  const GamesAdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final storeId = Provider.of<StoreProvider>(
      context,
      listen: false,
    ).currentStore?.id;

    return Scaffold(
      appBar: AppBar(title: const Text('游戏管理')),
      body: storeId == null
          ? const Center(child: Text('请先选择门店'))
          : _GamesList(storeId: storeId),
    );
  }
}

class _GamesList extends StatefulWidget {
  final String storeId;

  const _GamesList({required this.storeId});

  @override
  State<_GamesList> createState() => _GamesListState();
}

class _GamesListState extends State<_GamesList> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<GameProvider>(
        context,
        listen: false,
      ).loadGames(widget.storeId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(
      builder: (context, gameProvider, _) {
        final games = gameProvider.games;
        if (gameProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final totalCopies = games.fold<int>(0, (s, g) => s + g.totalCount);
        final borrowed = games.fold<int>(
          0,
          (s, g) => s + (g.totalCount - g.availableCount),
        );

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: _SummaryCard(
                      title: '游戏种类',
                      value: '${games.length}',
                      icon: Icons.casino,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SummaryCard(
                      title: '当前借出',
                      value: '$borrowed / $totalCopies',
                      icon: Icons.arrow_outward,
                      color: AppTheme.secondaryColor,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: games.length,
                itemBuilder: (context, index) {
                  return _GameTile(game: games[index]);
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GameTile extends StatelessWidget {
  final Game game;

  const _GameTile({required this.game});

  @override
  Widget build(BuildContext context) {
    final borrowed = game.totalCount - game.availableCount;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.casino, color: AppTheme.primaryColor),
        title: Text(game.name),
        subtitle: Text(
          '${game.type} · 库存 ${game.availableCount}/${game.totalCount}',
        ),
        trailing: Text(
          borrowed > 0 ? '借出 $borrowed' : '全部在库',
          style: TextStyle(
            color: borrowed > 0
                ? AppTheme.secondaryColor
                : AppTheme.successColor,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
