import 'package:flutter/material.dart';
import '../config/theme.dart';

class FeeDisplay extends StatelessWidget {
  final double totalFee;
  final int people;
  final Duration elapsed;
  final double entryFee;
  final double hourlyFee;

  const FeeDisplay({
    super.key,
    required this.totalFee,
    required this.people,
    required this.elapsed,
    this.entryFee = 30,
    this.hourlyFee = 20,
  });

  @override
  Widget build(BuildContext context) {
    final hours = elapsed.inMinutes / 60;
    final isOvertime = hours > 2;
    final overtimeHours = isOvertime ? hours - 2 : 0;
    final baseFee = entryFee * people;
    final overtimeFee = hourlyFee * overtimeHours * people;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '费用明细',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            ),
            const Divider(),
            // Base fee
            _buildFeeRow(
              '入场费（2小时内）',
              '¥${baseFee.toStringAsFixed(1)}',
              '$people人 × ¥$entryFee',
            ),
            // Overtime fee
            if (isOvertime) ...[
              const SizedBox(height: 8),
              _buildFeeRow(
                '超时费',
                '¥${overtimeFee.toStringAsFixed(1)}',
                '${overtimeHours.toStringAsFixed(1)}小时 × $people人 × ¥$hourlyFee',
              ),
            ],
            const Divider(),
            // Total
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '合计',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text(
                  '¥${totalFee.toStringAsFixed(1)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeeRow(String label, String value, String detail) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label),
            Text(
              detail,
              style: TextStyle(color: Colors.grey[600], fontSize: 11),
            ),
          ],
        ),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}

class FeeBreakdown extends StatelessWidget {
  final Duration elapsed;
  final int people;
  final double entryFee;
  final double hourlyFee;

  const FeeBreakdown({
    super.key,
    required this.elapsed,
    required this.people,
    this.entryFee = 30,
    this.hourlyFee = 20,
  });

  @override
  Widget build(BuildContext context) {
    final hours = elapsed.inMinutes / 60;
    final isOvertime = hours > 2;
    final overtimeHours = isOvertime ? hours - 2 : 0;
    final baseFee = entryFee * people;
    final overtimeFee = hourlyFee * overtimeHours * people;
    final total = baseFee + overtimeFee;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildRow('入场费', '¥${baseFee.toStringAsFixed(1)}'),
          if (isOvertime) _buildRow('超时费', '¥${overtimeFee.toStringAsFixed(1)}'),
          const Divider(),
          _buildRow('合计', '¥${total.toStringAsFixed(1)}', isBold: true),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: isBold ? 16 : 14,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: isBold ? 18 : 14,
              color: isBold ? AppTheme.primaryColor : null,
            ),
          ),
        ],
      ),
    );
  }
}