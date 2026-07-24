import 'package:flutter/material.dart';
import '../../config/theme.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('数据统计')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Today's summary
            const Text(
              '今日概览',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _StatCard(title: '营收', value: '¥2,580', icon: Icons.attach_money, color: AppTheme.successColor)),
                const SizedBox(width: 12),
                Expanded(child: _StatCard(title: '客流', value: '45人', icon: Icons.people, color: AppTheme.primaryColor)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _StatCard(title: '订单', value: '28单', icon: Icons.receipt, color: AppTheme.secondaryColor)),
                const SizedBox(width: 12),
                Expanded(child: _StatCard(title: '游戏借用', value: '12次', icon: Icons.casino, color: Colors.purple)),
              ],
            ),
            const SizedBox(height: 24),
            // Revenue chart placeholder
            const Text(
              '营收趋势',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Card(
              child: Container(
                height: 200,
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildChartBar(60, '一'),
                        _buildChartBar(80, '二'),
                        _buildChartBar(45, '三'),
                        _buildChartBar(90, '四'),
                        _buildChartBar(70, '五'),
                        _buildChartBar(95, '六'),
                        _buildChartBar(100, '日'),
                      ],
                    ),
                    const Spacer(),
                    const Text(
                      '本周营收走势',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Popular games
            const Text(
              '热门游戏',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            _buildPopularGame('卡坦岛', 15, 0.3),
            _buildPopularGame('狼人杀', 12, 0.25),
            _buildPopularGame('德国心脏病', 10, 0.2),
            _buildPopularGame('璀璨宝石', 8, 0.15),
            _buildPopularGame('UNO', 5, 0.1),
            const SizedBox(height: 24),
            // Peak hours
            const Text(
              '高峰时段',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildTimeSlot('10:00-14:00', '午高峰'),
                    Container(width: 1, height: 40, color: Colors.grey[300]),
                    _buildTimeSlot('17:00-21:00', '晚高峰'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartBar(double height, String label) {
    return Column(
      children: [
        Container(
          width: 24,
          height: height,
          decoration: BoxDecoration(
            color: AppTheme.primaryColor,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
      ],
    );
  }

  Widget _buildPopularGame(String name, int count, double percentage) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.w500)),
              Text('$count次', style: TextStyle(color: Colors.grey[600])),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: percentage,
            backgroundColor: Colors.grey[200],
            valueColor: const AlwaysStoppedAnimation(AppTheme.primaryColor),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeSlot(String time, String label) {
    return Column(
      children: [
        Text(time, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
      ],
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
            Row(
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: 8),
                Text(title, style: TextStyle(color: Colors.grey[600])),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}