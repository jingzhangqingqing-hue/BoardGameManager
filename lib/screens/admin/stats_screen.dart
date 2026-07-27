import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/store_provider.dart';
import '../../services/stats_service.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late Future<StoreStats>? _stats;

  @override
  void initState() {
    super.initState();
    final storeId = context.read<StoreProvider>().currentStore?.id;
    _stats = storeId == null ? null : StatsService().getStoreStats(storeId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('数据统计'),
        actions: [
          IconButton(
            tooltip: '刷新',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _stats == null
          ? const Center(child: Text('请先选择门店'))
          : FutureBuilder<StoreStats>(
              future: _stats,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData) {
                  return const Center(child: Text('统计数据加载失败'));
                }
                return _StatsBody(stats: snapshot.data!);
              },
            ),
    );
  }

  void _refresh() {
    final storeId = context.read<StoreProvider>().currentStore?.id;
    if (storeId == null) return;
    setState(() => _stats = StatsService().getStoreStats(storeId));
  }
}

class _StatsBody extends StatelessWidget {
  final StoreStats stats;

  const _StatsBody({required this.stats});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          '今日概览',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                title: '营收',
                value: '¥${stats.revenue.toStringAsFixed(0)}',
                icon: Icons.payments_outlined,
                color: AppTheme.successColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                title: '客流',
                value: '${stats.visitors}人',
                icon: Icons.people_outline,
                color: AppTheme.primaryColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                title: '订单',
                value: '${stats.orderCount}单',
                icon: Icons.receipt_long_outlined,
                color: AppTheme.secondaryColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                title: '游戏借用',
                value: '${stats.borrowCount}次',
                icon: Icons.casino_outlined,
                color: Colors.teal,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Text(
          '近七日营收',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        _RevenueChart(data: stats.dailyRevenue),
        const SizedBox(height: 24),
        const Text(
          '热门游戏',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        if (stats.popularGames.every((game) => game.count == 0))
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text('暂无借用数据')),
          )
        else
          ...stats.popularGames
              .where((game) => game.count > 0)
              .map(
                (game) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.casino_outlined),
                  title: Text(game.name),
                  trailing: Text('${game.count} 次'),
                ),
              ),
      ],
    );
  }
}

class _RevenueChart extends StatelessWidget {
  final List<DailyRevenue> data;

  const _RevenueChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final maxAmount = data.fold<double>(
      1,
      (max, item) => item.amount > max ? item.amount : max,
    );
    const weekday = ['一', '二', '三', '四', '五', '六', '日'];
    return SizedBox(
      height: 190,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: data.map((item) {
          final height = 20 + 110 * (item.amount / maxAmount);
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  item.amount == 0 ? '' : item.amount.toStringAsFixed(0),
                  style: const TextStyle(fontSize: 10),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 24,
                  height: height,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '周${weekday[item.date.weekday - 1]}',
                  style: const TextStyle(fontSize: 10),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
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
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 8),
            Text(title, style: TextStyle(color: Colors.grey[600])),
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
