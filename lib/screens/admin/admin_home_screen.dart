import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app.dart';
import '../../config/theme.dart';
import '../../models/store.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/store_provider.dart';
import 'customers_screen.dart';
import 'game_inventory_screen.dart';
import 'games_admin_screen.dart';
import 'orders_screen.dart';
import 'seats_screen.dart';
import 'stats_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final storeProvider = Provider.of<StoreProvider>(context, listen: false);
      if (storeProvider.stores.isEmpty) {
        await storeProvider.loadStores();
      }
      if (!mounted) return;
      final user = context.read<AuthProvider>().user;
      final stores = _visibleStores(storeProvider, user);
      if (stores.isNotEmpty &&
          !stores.any((store) => store.id == storeProvider.currentStore?.id)) {
        await storeProvider.selectStore(stores.first.id);
      }
    });
  }

  void _showStorePicker() {
    final storeProvider = Provider.of<StoreProvider>(context, listen: false);
    final user = context.read<AuthProvider>().user;
    final stores = _visibleStores(storeProvider, user);
    showModalBottomSheet(
      context: context,
      builder: (ctx) => stores.isEmpty
          ? const Center(child: Text('当前账号没有已授权门店'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: stores.length,
              itemBuilder: (_, i) {
                final store = stores[i];
                return ListTile(
                  title: Text(store.name),
                  subtitle: Text(store.address),
                  onTap: () async {
                    await storeProvider.selectStore(store.id);
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) setState(() {});
                  },
                );
              },
            ),
    );
  }

  List<Store> _visibleStores(StoreProvider provider, User? user) {
    if (user?.role == 'admin') return provider.stores;
    if (user?.role != 'staff') return const [];
    return provider.stores
        .where((store) => user!.storeIds.contains(store.id))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user?.role != 'admin' && user?.role != 'staff') {
      return Scaffold(
        appBar: AppBar(title: const Text('管理端')),
        body: const Center(child: Text('当前账号没有门店管理权限')),
      );
    }
    return Consumer<StoreProvider>(
      builder: (context, storeProvider, _) {
        final visibleStores = _visibleStores(storeProvider, user);
        final store =
            visibleStores.any(
              (item) => item.id == storeProvider.currentStore?.id,
            )
            ? storeProvider.currentStore
            : null;
        final seats = store == null
            ? const <Seat>[]
            : storeProvider.seats
                  .where((seat) => seat.storeId == store.id)
                  .toList();
        final availableSeats = seats
            .where((s) => s.status == 'available')
            .length;
        final activePeople = store == null
            ? 0
            : storeProvider.activeSessions
                  .where((session) => session.storeId == store.id)
                  .fold<int>(0, (total, session) => total + session.people);

        return Scaffold(
          appBar: AppBar(
            title: const Text('管理端'),
            actions: [
              IconButton(
                icon: const Icon(Icons.swap_horiz),
                onPressed: _showStorePicker,
              ),
              IconButton(
                icon: const Icon(Icons.logout),
                onPressed: () async {
                  await Provider.of<AuthProvider>(
                    context,
                    listen: false,
                  ).signOut();
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => const RoleSelectionScreen(),
                    ),
                    (_) => false,
                  );
                },
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.store,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    title: const Text('当前门店'),
                    subtitle: Text(store?.name ?? '请选择门店'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _showStorePicker,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        title: '在场人数',
                        value: '$activePeople',
                        icon: Icons.people,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        title: '空闲座位',
                        value: seats.isEmpty
                            ? '-'
                            : '$availableSeats/${seats.length}',
                        icon: Icons.event_seat,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  '快捷操作',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.9,
                  children: [
                    _QuickActionButton(
                      icon: Icons.event_seat,
                      label: '座位管理',
                      color: AppTheme.primaryColor,
                      onTap: () => _open(context, const SeatsScreen()),
                    ),
                    _QuickActionButton(
                      icon: Icons.people,
                      label: '当前顾客',
                      color: AppTheme.successColor,
                      onTap: () => _open(context, const CustomersScreen()),
                    ),
                    _QuickActionButton(
                      icon: Icons.receipt_long,
                      label: '订单管理',
                      color: AppTheme.secondaryColor,
                      onTap: () => _open(context, const OrdersScreen()),
                    ),
                    _QuickActionButton(
                      icon: Icons.casino,
                      label: '游戏管理',
                      color: Colors.purple,
                      onTap: () => _open(context, const GamesAdminScreen()),
                    ),
                    _QuickActionButton(
                      icon: Icons.inventory,
                      label: '库存管理',
                      color: Colors.orange,
                      onTap: () => _open(context, const GameInventoryScreen()),
                    ),
                    _QuickActionButton(
                      icon: Icons.bar_chart,
                      label: '数据统计',
                      color: Colors.teal,
                      onTap: () => _open(context, const StatsScreen()),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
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
                Icon(icon, size: 20, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                Text(title, style: TextStyle(color: Colors.grey[600])),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
