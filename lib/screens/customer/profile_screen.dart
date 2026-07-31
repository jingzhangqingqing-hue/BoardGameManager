import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/order_service.dart';
import '../../services/store_service.dart';
import 'account_link_screen.dart';
import 'game_history_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final userName = auth.user?.name ?? '游客用户';
    final memberLevel = auth.user?.memberLevel ?? 'normal';
    final levelLabel = memberLevel == 'vip' ? 'VIP 会员' : '普通会员';

    return Scaffold(
      appBar: AppBar(title: const Text('我的')),
      body: ListView(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 40,
                  backgroundColor: AppTheme.primaryColor,
                  child: Icon(Icons.person, size: 40, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '会员等级：$levelLabel',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          _buildMenuSection(context, '我的预约', Icons.calendar_today, () {
            _showBookings(context);
          }),
          _buildMenuSection(context, '游戏记录', Icons.emoji_events_outlined, () {
            final userId = auth.user?.id;
            if (userId == null) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => GameHistoryScreen(userId: userId),
              ),
            );
          }),
          _buildMenuSection(context, '我的订单', Icons.receipt_long_outlined, () {
            _showOrders(context);
          }),
          _buildMenuSection(context, '账号绑定', Icons.link, () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AccountLinkScreen()),
            );
          }),
          _buildMenuSection(context, '设置', Icons.settings, () {}),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton(
              onPressed: () async {
                await auth.signOut();
                if (!context.mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => const RoleSelectionScreen(),
                  ),
                  (_) => false,
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.errorColor,
                side: const BorderSide(color: AppTheme.errorColor),
              ),
              child: const Text('退出登录'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showOrders(BuildContext context) async {
    final userId = context.read<AuthProvider>().user?.id;
    if (userId == null) return;
    final orders = await OrderService().getOrders(userId);
    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        if (orders.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('暂无订单')),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: orders.length,
          itemBuilder: (_, index) {
            final order = orders[index];
            return ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: Text(
                order.items
                    .map((item) => '${item.name}×${item.quantity}')
                    .join('、'),
              ),
              subtitle: Text(
                '¥${order.totalPrice.toStringAsFixed(1)} · '
                '${_orderStatus(order.status)}',
              ),
            );
          },
        );
      },
    );
  }

  String _orderStatus(String status) {
    switch (status) {
      case 'pending':
        return '待处理';
      case 'processing':
        return '制作中';
      case 'completed':
        return '已完成';
      default:
        return status;
    }
  }

  Future<void> _showBookings(BuildContext context) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final userId = auth.user?.id;
    if (userId == null) return;

    final bookings = await StoreService().getUserBookings(userId);
    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        if (bookings.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('暂无预约记录')),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: bookings.length,
          itemBuilder: (_, i) {
            final b = bookings[i];
            return ListTile(
              leading: const Icon(Icons.event_seat),
              title: Text('${b.date.month}/${b.date.day} ${b.time}'),
              subtitle: Text(
                '${b.people} 人 · ${b.durationMinutes ~/ 60} 小时 · '
                '${_bookingStatus(b.status)}',
              ),
              trailing: b.status == 'pending' || b.status == 'confirmed'
                  ? TextButton(
                      onPressed: () async {
                        await StoreService().cancelBooking(b.id);
                        if (!ctx.mounted || !context.mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(const SnackBar(content: Text('预约已取消')));
                      },
                      child: const Text('取消'),
                    )
                  : null,
            );
          },
        );
      },
    );
  }

  String _bookingStatus(String status) {
    switch (status) {
      case 'pending':
        return '待确认';
      case 'confirmed':
        return '已确认';
      case 'checked_in':
        return '已签到';
      case 'cancelled':
        return '已取消';
      default:
        return status;
    }
  }

  Widget _buildMenuSection(
    BuildContext context,
    String title,
    IconData icon,
    VoidCallback onTap,
  ) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.primaryColor),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: onTap,
    );
  }
}
