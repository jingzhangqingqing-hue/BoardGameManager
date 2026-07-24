import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/store_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final userName = auth.user?.name ?? '游客用户';
    final memberLevel = auth.user?.memberLevel ?? 'normal';
    final levelLabel =
        memberLevel == 'vip' ? 'VIP 会员' : '普通会员';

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
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text('会员等级：$levelLabel',
                          style: TextStyle(color: Colors.grey[600])),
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
          _buildMenuSection(context, '账号绑定', Icons.link, () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('BGG/集石绑定功能开发中')),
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
                  MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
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
              subtitle: Text('${b.people} 人 · ${b.status}'),
            );
          },
        );
      },
    );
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
