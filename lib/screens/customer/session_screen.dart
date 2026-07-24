import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../config/theme.dart';
import '../../models/store.dart';
import '../../providers/store_provider.dart';
import 'cart_screen.dart';
import 'games_screen.dart';

class SessionScreen extends StatefulWidget {
  final Store store;
  final Session session;

  const SessionScreen({
    super.key,
    required this.store,
    required this.session,
  });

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
    final hours = _elapsed.inMinutes / 60;
    if (hours <= 2) {
      _currentFee = AppConfig.entryFee * widget.session.people;
    } else {
      final extraHours = hours - 2;
      _currentFee = AppConfig.entryFee * widget.session.people +
          AppConfig.hourlyFee * extraHours * widget.session.people;
    }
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
            child: const Text('结束', style: TextStyle(color: AppTheme.errorColor)),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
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
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              CartScreen(sessionId: widget.session.id),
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
                          builder: (_) =>
                              GamesScreen(storeId: widget.store.id),
                        ),
                      );
                    },
                    icon: const Icon(Icons.casino),
                    label: const Text('借游戏'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeeRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(value,
              style: TextStyle(
                  fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }

  void _endSession() {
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
              final storeProvider =
                  Provider.of<StoreProvider>(context, listen: false);
              await storeProvider.endSession(
                  widget.session.id, _currentFee);
              if (!context.mounted) return;
              Navigator.popUntil(context, (route) => route.isFirst);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                      '已结束计费，共 ¥${_currentFee.toStringAsFixed(1)}'),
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
