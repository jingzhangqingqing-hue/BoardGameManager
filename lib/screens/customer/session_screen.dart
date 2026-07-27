import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/game.dart';
import '../../models/store.dart';
import '../../providers/store_provider.dart';
import '../../providers/game_provider.dart';
import 'cart_screen.dart';
import 'game_record_screen.dart';
import 'games_screen.dart';

class SessionScreen extends StatefulWidget {
  final Store store;
  final Session session;

  const SessionScreen({super.key, required this.store, required this.session});

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  Timer? _timer;
  Duration _elapsed = Duration.zero;
  double _currentFee = 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
    _calculateFee();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GameProvider>().loadActiveBorrows(
        userId: widget.session.userId,
        sessionId: widget.session.id,
      );
    });
  }

  void _startTimer() {
    _elapsed = DateTime.now().difference(widget.session.startTime);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        _elapsed = DateTime.now().difference(widget.session.startTime);
        _calculateFee();
      });
    });
  }

  void _calculateFee() {
    final pricing = widget.store.pricing;
    _currentFee = widget.session.calculateFee(
      pricing.entryFee,
      pricing.hourlyFee,
      includedMinutes: pricing.includedMinutes,
    );
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('当前消费'),
        actions: [
          TextButton(
            onPressed: _endSession,
            child: const Text(
              '结束',
              style: TextStyle(color: AppTheme.errorColor),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Text(
                    '已用时长',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _formatDuration(_elapsed),
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildFeeRow('门店', widget.store.name),
                  _buildFeeRow('人数', '${widget.session.people} 人'),
                  const Divider(),
                  _buildFeeRow(
                    '合计',
                    '¥${_currentFee.toStringAsFixed(1)}',
                    isBold: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CartScreen(
                          sessionId: widget.session.id,
                          storeId: widget.store.id,
                          userId: widget.session.userId,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.shopping_cart),
                  label: const Text('点单'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GamesScreen(
                          storeId: widget.store.id,
                          sessionId: widget.session.id,
                          userId: widget.session.userId,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.casino),
                  label: const Text('借游戏'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Consumer<GameProvider>(
            builder: (context, provider, _) {
              if (provider.activeBorrows.isEmpty) {
                return const SizedBox.shrink();
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '本局借用',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  ...provider.activeBorrows.map(
                    (borrow) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.casino_outlined),
                      title: Text(borrow.gameName ?? '桌游'),
                      trailing: TextButton(
                        onPressed: () => _finishGame(borrow),
                        child: const Text('结束并记录'),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _finishGame(GameBorrow borrow) async {
    final game = context.read<GameProvider>().games.where(
      (g) => g.id == borrow.gameId,
    );
    if (game.isEmpty) return;
    final recorded = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => GameRecordScreen(
          game: game.first,
          sessionId: widget.session.id,
          currentUserId: widget.session.userId,
        ),
      ),
    );
    if (recorded != true || !mounted) return;
    final provider = context.read<GameProvider>();
    final returned = await provider.returnBorrow(borrow.id);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(returned ? '战绩已保存，游戏已归还' : '归还失败')));
  }

  Widget _buildFeeRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  void _endSession() {
    if (context.read<GameProvider>().activeBorrows.isNotEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('请先结束并记录所有借用中的游戏')));
      return;
    }
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认结束'),
        content: Text('应付总额：¥${_currentFee.toStringAsFixed(1)}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final storeProvider = Provider.of<StoreProvider>(
                context,
                listen: false,
              );
              final completed = await storeProvider.endSession(
                widget.session.id,
                _currentFee,
              );
              if (!context.mounted) return;
              if (completed == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(storeProvider.error ?? '结算失败')),
                );
                return;
              }
              Navigator.popUntil(context, (route) => route.isFirst);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('已结束计费，共 ¥${completed.fee.toStringAsFixed(1)}'),
                ),
              );
            },
            child: const Text('确认支付'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
