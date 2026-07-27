import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import 'home_screen.dart';

class CustomerLoginScreen extends StatefulWidget {
  const CustomerLoginScreen({super.key});

  @override
  State<CustomerLoginScreen> createState() => _CustomerLoginScreenState();
}

class _CustomerLoginScreenState extends State<CustomerLoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  bool _submitting = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('顾客登录')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 36),
            const Icon(
              Icons.casino_outlined,
              size: 72,
              color: AppTheme.primaryColor,
            ),
            const SizedBox(height: 28),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              maxLength: 11,
              decoration: const InputDecoration(
                labelText: '手机号',
                prefixIcon: Icon(Icons.phone_android),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _submitting ? null : _loginWithPhone,
                icon: const Icon(Icons.login),
                label: const Text('手机号登录'),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '其他方式',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _submitting ? null : _loginWithWechat,
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text('微信登录'),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _submitting ? null : _loginAsGuest,
              child: const Text('游客体验'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loginWithPhone() async {
    final phone = _phoneController.text.trim();
    if (!RegExp(r'^1\d{10}$').hasMatch(phone)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('请输入正确的 11 位手机号')));
      return;
    }
    await _submit(() => context.read<AuthProvider>().signInWithPhone(phone));
  }

  Future<void> _loginWithWechat() async {
    await _submit(
      () => context.read<AuthProvider>().signInWithWechat('demo-wechat-openid'),
    );
  }

  Future<void> _loginAsGuest() async {
    await _submit(() async {
      await context.read<AuthProvider>().signInAsGuest(role: 'customer');
      return true;
    });
  }

  Future<void> _submit(Future<bool> Function() login) async {
    setState(() => _submitting = true);
    final success = await login();
    if (!mounted) return;
    if (!success) {
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.read<AuthProvider>().error ?? '登录失败，请稍后重试'),
        ),
      );
      return;
    }
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const CustomerHomeScreen()),
      (_) => false,
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }
}
