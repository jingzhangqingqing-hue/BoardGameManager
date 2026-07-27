import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/game.dart';
import '../../providers/game_provider.dart';
import '../../widgets/game_card.dart';
import 'game_detail_screen.dart';

class GamesScreen extends StatefulWidget {
  final String storeId;
  final String? sessionId;
  final String? userId;

  const GamesScreen({
    super.key,
    required this.storeId,
    this.sessionId,
    this.userId,
  });

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  String _searchQuery = '';
  String _selectedCategory = '全部';

  final List<String> _categories = ['全部', '策略', '休闲', '派对', '亲子', '卡牌'];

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
    return Scaffold(
      appBar: AppBar(title: const Text('游戏库')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                hintText: '搜索游戏',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = category == _selectedCategory;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FilterChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (_) =>
                        setState(() => _selectedCategory = category),
                    selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Consumer<GameProvider>(
              builder: (context, gameProvider, _) {
                if (gameProvider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                return _buildGameList(gameProvider.games);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGameList(List<Game> games) {
    final filtered = games.where((game) {
      final matchesSearch = game.name.toLowerCase().contains(
        _searchQuery.toLowerCase(),
      );
      final matchesCategory =
          _selectedCategory == '全部' || game.type == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();

    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.casino_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              '暂无游戏',
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final game = filtered[index];
        return GameCard(
          name: game.name,
          type: game.type,
          availableCount: game.availableCount,
          totalCount: game.totalCount,
          imageUrl: game.imageUrl,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => GameDetailScreen(
                game: game,
                sessionId: widget.sessionId,
                userId: widget.userId,
              ),
            ),
          ),
          onBorrow:
              game.availableCount > 0 &&
                  widget.sessionId != null &&
                  widget.userId != null
              ? () => _borrowGame(context, game)
              : null,
        );
      },
    );
  }

  Future<void> _borrowGame(BuildContext context, Game game) async {
    final provider = Provider.of<GameProvider>(context, listen: false);
    final ok = await provider.borrowGame(
      gameId: game.id,
      userId: widget.userId!,
      sessionId: widget.sessionId!,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? '已借出《${game.name}》' : (provider.error ?? '借出失败')),
      ),
    );
  }
}
