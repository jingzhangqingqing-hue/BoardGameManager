import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/game.dart';
import '../../providers/game_provider.dart';
import '../../providers/store_provider.dart';

class GameInventoryScreen extends StatelessWidget {
  const GameInventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final storeId = Provider.of<StoreProvider>(
      context,
      listen: false,
    ).currentStore?.id;

    return Scaffold(
      appBar: AppBar(title: const Text('库存管理')),
      body: storeId == null
          ? const Center(child: Text('请先选择门店'))
          : _InventoryBody(storeId: storeId),
    );
  }
}

class _InventoryBody extends StatefulWidget {
  final String storeId;

  const _InventoryBody({required this.storeId});

  @override
  State<_InventoryBody> createState() => _InventoryBodyState();
}

class _InventoryBodyState extends State<_InventoryBody> {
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

  Future<void> _addGame() async {
    final provider = context.read<GameProvider>();
    final nameController = TextEditingController();
    final typeController = TextEditingController(text: '策略');
    final countController = TextEditingController(text: '1');
    final bggController = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新增游戏'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: '游戏名称'),
            ),
            TextField(
              controller: typeController,
              decoration: const InputDecoration(labelText: '类型'),
            ),
            TextField(
              controller: countController,
              decoration: const InputDecoration(labelText: '数量'),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: bggController,
              decoration: const InputDecoration(labelText: 'BGG ID（可选）'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('添加'),
          ),
        ],
      ),
    );

    if (ok != true || nameController.text.trim().isEmpty) return;

    final count = int.tryParse(countController.text) ?? 1;
    final game = await provider.addGame(
      Game(
        id: '',
        storeId: widget.storeId,
        name: nameController.text.trim(),
        type: typeController.text.trim(),
        totalCount: count,
        availableCount: count,
        bggId: bggController.text.trim().isEmpty
            ? null
            : bggController.text.trim(),
      ),
    );

    if (!mounted) return;
    if (game == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(provider.error ?? '新增失败')));
    }
  }

  Future<void> _editGame(Game game) async {
    final nameController = TextEditingController(text: game.name);
    final typeController = TextEditingController(text: game.type);
    final totalController = TextEditingController(text: '${game.totalCount}');
    final availableController = TextEditingController(
      text: '${game.availableCount}',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('编辑库存'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: '游戏名称'),
              ),
              TextField(
                controller: typeController,
                decoration: const InputDecoration(labelText: '类型'),
              ),
              TextField(
                controller: totalController,
                decoration: const InputDecoration(labelText: '总库存'),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: availableController,
                decoration: const InputDecoration(labelText: '可借库存'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final provider = context.read<GameProvider>();
    final saved = await provider.updateGame(game.id, {
      'name': nameController.text.trim(),
      'type': typeController.text.trim(),
      'totalCount': int.tryParse(totalController.text) ?? game.totalCount,
      'availableCount':
          int.tryParse(availableController.text) ?? game.availableCount,
    });
    if (!mounted || saved) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(provider.error ?? '保存失败')));
  }

  void _showActions(Game game, GameProvider provider) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(game.name),
              subtitle: Text('可借 ${game.availableCount}/${game.totalCount}'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('编辑资料与数量'),
              onTap: () {
                Navigator.pop(ctx);
                _editGame(game);
              },
            ),
            ListTile(
              leading: const Icon(Icons.add_box_outlined),
              title: const Text('入库 1 套'),
              onTap: () async {
                Navigator.pop(ctx);
                await provider.updateGame(game.id, {
                  'availableCount': game.availableCount + 1,
                  'totalCount': game.totalCount + 1,
                });
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.build_outlined,
                color: AppTheme.errorColor,
              ),
              title: const Text('报损 1 套'),
              onTap: () async {
                Navigator.pop(ctx);
                await provider.reportDamage(game.id);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.archive_outlined,
                color: AppTheme.errorColor,
              ),
              title: const Text('下架游戏'),
              onTap: () async {
                Navigator.pop(ctx);
                await provider.updateGame(game.id, {'status': 'archived'});
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(
      builder: (context, gameProvider, _) {
        final lowStock = gameProvider.games
            .where((g) => g.availableCount <= 1)
            .toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: InkWell(
                onTap: _addGame,
                borderRadius: BorderRadius.circular(12),
                child: const Padding(
                  padding: EdgeInsets.all(24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add, color: AppTheme.primaryColor, size: 32),
                      SizedBox(width: 12),
                      Text(
                        '新增游戏',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (lowStock.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                '库存预警',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              ...lowStock.map(
                (g) => ListTile(
                  leading: const Icon(
                    Icons.warning,
                    color: AppTheme.errorColor,
                  ),
                  title: Text(g.name),
                  subtitle: Text('仅剩 ${g.availableCount} 套'),
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Text(
              '全部库存',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            ...gameProvider.games.map(
              (g) => Card(
                child: ListTile(
                  title: Text(g.name),
                  subtitle: Text(
                    '${g.type} · ${g.availableCount}/${g.totalCount}',
                  ),
                  trailing: IconButton(
                    tooltip: '库存操作',
                    icon: const Icon(Icons.more_vert),
                    onPressed: () => _showActions(g, gameProvider),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
