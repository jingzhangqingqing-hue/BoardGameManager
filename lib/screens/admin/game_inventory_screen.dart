import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/game.dart';
import '../../providers/game_provider.dart';
import '../../providers/store_provider.dart';
import '../../services/game_service.dart';

class GameInventoryScreen extends StatelessWidget {
  const GameInventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final storeId =
        Provider.of<StoreProvider>(context, listen: false).currentStore?.id;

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
      Provider.of<GameProvider>(context, listen: false)
          .loadGames(widget.storeId);
    });
  }

  Future<void> _addGame() async {
    final nameController = TextEditingController();
    final typeController = TextEditingController(text: '策略');
    final countController = TextEditingController(text: '1');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新增游戏'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: nameController, decoration: const InputDecoration(labelText: '游戏名称')),
            TextField(
                controller: typeController, decoration: const InputDecoration(labelText: '类型')),
            TextField(
                controller: countController,
                decoration: const InputDecoration(labelText: '数量'),
                keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('添加')),
        ],
      ),
    );

    if (ok != true || nameController.text.trim().isEmpty) return;

    final count = int.tryParse(countController.text) ?? 1;
    await GameService().addGame(Game(
      id: '',
      storeId: widget.storeId,
      name: nameController.text.trim(),
      type: typeController.text.trim(),
      totalCount: count,
      availableCount: count,
    ));

    if (mounted) {
      await Provider.of<GameProvider>(context, listen: false)
          .loadGames(widget.storeId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(
      builder: (context, gameProvider, _) {
        final lowStock =
            gameProvider.games.where((g) => g.availableCount <= 1).toList();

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
                      Text('新增游戏',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryColor)),
                    ],
                  ),
                ),
              ),
            ),
            if (lowStock.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('库存预警',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              ...lowStock.map(
                (g) => ListTile(
                  leading: const Icon(Icons.warning, color: AppTheme.errorColor),
                  title: Text(g.name),
                  subtitle: Text('仅剩 ${g.availableCount} 套'),
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Text('全部库存',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ...gameProvider.games.map(
              (g) => Card(
                child: ListTile(
                  title: Text(g.name),
                  subtitle: Text('${g.type} · ${g.availableCount}/${g.totalCount}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.add_box_outlined),
                    onPressed: () async {
                      await GameService().updateGame(g.id, {
                        'availableCount': g.availableCount + 1,
                        'totalCount': g.totalCount + 1,
                      });
                      if (context.mounted) {
                        await gameProvider.loadGames(widget.storeId);
                      }
                    },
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
