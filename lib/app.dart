import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/app_config.dart';
import 'config/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/game_provider.dart';
import 'providers/store_provider.dart';
import 'screens/admin/admin_home_screen.dart';
import 'screens/customer/home_screen.dart';
import 'screens/customer/login_screen.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => StoreProvider()),
        ChangeNotifierProvider(create: (_) => GameProvider()),
      ],
      child: MaterialApp(
        title: '桌游店',
        theme: AppTheme.lightTheme,
        debugShowCheckedModeBanner: false,
        home: const AuthWrapper(),
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    if (authProvider.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final user = authProvider.user;
    if (user != null) {
      return user.role == 'admin' || user.role == 'staff'
          ? const AdminHomeScreen()
          : const CustomerHomeScreen();
    }

    return const RoleSelectionScreen();
  }
}

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  Future<void> _enterAsCustomer(BuildContext context) async {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CustomerLoginScreen()),
    );
  }

  Future<void> _enterAsAdmin(BuildContext context) async {
    if (AppConfig.useFirebase) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const CustomerLoginScreen(requiredRole: 'admin'),
        ),
      );
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final storeProvider = Provider.of<StoreProvider>(context, listen: false);
    await auth.signInAsGuest(role: 'admin');
    await storeProvider.loadStores();
    if (storeProvider.stores.isNotEmpty) {
      await storeProvider.selectStore(storeProvider.stores.first.id);
    }
    if (!context.mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const AdminHomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.casino_outlined,
                size: 80,
                color: AppTheme.primaryColor,
              ),
              const SizedBox(height: 24),
              Text(
                '桌游店',
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '选择您的身份',
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 8),
              Text(
                AppConfig.useDemoMode
                    ? '演示模式 · 签到码 ${AppConfig.demoCheckinCode}'
                    : '云端模式 · 数据实时同步',
                style: TextStyle(color: Colors.grey[600], fontSize: 13),
              ),
              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => _enterAsCustomer(context),
                  child: const Text('我是顾客'),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => _enterAsAdmin(context),
                  child: const Text('我是店员/店长'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
