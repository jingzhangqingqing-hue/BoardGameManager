import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../admin/admin_home_screen.dart';
import 'home_screen.dart';

class CustomerLoginScreen extends StatefulWidget {
  const CustomerLoginScreen({super.key, this.requiredRole = 'customer'});

  final String requiredRole;

  @override
  State<CustomerLoginScreen> createState() => _CustomerLoginScreenState();
}

class _CustomerLoginScreenState extends State<CustomerLoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  bool _submitting = false;
  bool _codeSent = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.requiredRole == 'admin' ? '管理端登录' : '顾客登录'),
      ),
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
            if (_codeSent) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: '短信验证码',
                  prefixIcon: Icon(Icons.password),
                ),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _submitting ? null : _loginWithPhone,
                icon: const Icon(Icons.login),
                label: Text(
                  _codeSent
                      ? '验证并登录'
                      : (AppConfig.useDemoMode ? '手机号登录' : '获取验证码'),
                ),
              ),
            ),
            if (widget.requiredRole == 'customer') ...[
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
    if (AppConfig.useDemoMode) {
      await _submit(() => context.read<AuthProvider>().signInWithPhone(phone));
      return;
    }

    if (!_codeSent) {
      setState(() => _submitting = true);
      final sent = await context.read<AuthProvider>().requestPhoneCode(phone);
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _codeSent = sent;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            sent ? '验证码已发送' : (context.read<AuthProvider>().error ?? '验证码发送失败'),
          ),
        ),
      );
      return;
    }

    final code = _codeController.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('请输入 6 位短信验证码')));
      return;
    }
    await _submit(() => context.read<AuthProvider>().verifyPhoneCode(code));
  }

  Future<void> _loginWithWechat() async {
    if (AppConfig.useFirebase) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('微信开放平台 SDK 配置完成后即可启用')));
      return;
    }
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
    final auth = context.read<AuthProvider>();
    if (widget.requiredRole == 'admin' &&
        auth.user?.role != 'admin' &&
        auth.user?.role != 'staff') {
      await auth.signOut();
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('当前账号没有管理端权限')));
      return;
    }

    final destination = widget.requiredRole == 'admin'
        ? const AdminHomeScreen()
        : const CustomerHomeScreen();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => destination),
      (_) => false,
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }
}
