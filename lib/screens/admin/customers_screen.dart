import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../config/theme.dart';
import '../../providers/store_provider.dart';

class CustomersScreen extends StatelessWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('当前顾客')),
      body: Consumer<StoreProvider>(
        builder: (context, storeProvider, _) {
          final sessions = storeProvider.activeSessions;
          if (sessions.isEmpty) {
            return const Center(child: Text('当前没有进行中的会话'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sessions.length,
            itemBuilder: (context, index) {
              final session = sessions[index];
              final elapsed = DateTime.now().difference(session.startTime);
              final hours = elapsed.inMinutes / 60;
              double fee;
              if (hours <= 2) {
                fee = AppConfig.entryFee * session.people;
              } else {
                fee =
                    AppConfig.entryFee * session.people +
                    AppConfig.hourlyFee * (hours - 2) * session.people;
              }
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.primaryColor.withValues(
                      alpha: 0.1,
                    ),
                    child: Text('${session.people}'),
                  ),
                  title: Text('用户 ${session.userId.substring(0, 8)}...'),
                  subtitle: Text(
                    '已进行 ${elapsed.inHours}h ${elapsed.inMinutes % 60}m · '
                    '预估 ¥${fee.toStringAsFixed(0)}',
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      await storeProvider.endSession(session.id, fee);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('已结束该顾客会话')),
                        );
                      }
                    },
                    child: const Text('结束'),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
