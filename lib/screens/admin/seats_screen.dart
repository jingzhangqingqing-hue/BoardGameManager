import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/store.dart';
import '../../providers/store_provider.dart';
import '../../widgets/seat_card.dart';

class SeatsScreen extends StatelessWidget {
  const SeatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('座位管理')),
      body: Consumer<StoreProvider>(
        builder: (context, storeProvider, _) {
          final seats = storeProvider.seats;
          if (seats.isEmpty) {
            return const Center(child: Text('暂无座位数据，请先选择门店'));
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildLegend('空闲', AppTheme.successColor),
                    _buildLegend('占用', AppTheme.errorColor),
                    _buildLegend('预约', AppTheme.secondaryColor),
                  ],
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 1.2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: seats.length,
                  itemBuilder: (context, index) {
                    final seat = seats[index];
                    return SeatCard(
                      name: seat.name,
                      capacity: seat.capacity,
                      status: seat.status,
                      onTap: () =>
                          _showSeatActions(context, seat, storeProvider),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showSeatActions(
    BuildContext context,
    Seat seat,
    StoreProvider storeProvider,
  ) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('座位 ${seat.name}'),
              subtitle: Text('当前：${_statusLabel(seat.status)}'),
            ),
            ListTile(
              leading: const Icon(
                Icons.check_circle,
                color: AppTheme.successColor,
              ),
              title: const Text('设为空闲'),
              onTap: () async {
                await storeProvider.updateSeatStatus(seat.id, 'available');
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.person, color: AppTheme.errorColor),
              title: const Text('设为占用'),
              onTap: () async {
                await storeProvider.updateSeatStatus(seat.id, 'occupied');
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.schedule,
                color: AppTheme.secondaryColor,
              ),
              title: const Text('设为预约'),
              onTap: () async {
                await storeProvider.updateSeatStatus(seat.id, 'booked');
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'available':
        return '空闲';
      case 'occupied':
        return '占用';
      case 'booked':
        return '预约';
      default:
        return status;
    }
  }

  Widget _buildLegend(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
