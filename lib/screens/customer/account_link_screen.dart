import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/bgg_service.dart';

class AccountLinkScreen extends StatefulWidget {
  const AccountLinkScreen({super.key});

  @override
  State<AccountLinkScreen> createState() => _AccountLinkScreenState();
}

class _AccountLinkScreenState extends State<AccountLinkScreen> {
  late final TextEditingController _bggController;
  late final TextEditingController _jishiController;
  bool _savingBgg = false;
  bool _savingJishi = false;

  @override
  void initState() {
    super.initState();
    final accounts = context.read<AuthProvider>().user?.linkedAccounts;
    _bggController = TextEditingController(text: accounts?.bgg?.username ?? '');
    _jishiController = TextEditingController(
      text: accounts?.jishi?.userId ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<AuthProvider>().user?.linkedAccounts;
    return Scaffold(
      appBar: AppBar(title: const Text('账号绑定')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _AccountSection(
            icon: Icons.public,
            title: 'BoardGameGeek',
            status: accounts?.bgg == null
                ? '未绑定'
                : '已绑定 ${accounts!.bgg!.username}',
            controller: _bggController,
            hintText: 'BGG 用户名',
            saving: _savingBgg,
            onSave: _saveBgg,
          ),
          const SizedBox(height: 16),
          _AccountSection(
            icon: Icons.extension_outlined,
            title: '集石',
            status: accounts?.jishi == null
                ? '未绑定'
                : '已绑定 ${accounts!.jishi!.userId}',
            controller: _jishiController,
            hintText: '集石用户 ID',
            saving: _savingJishi,
            onSave: _saveJishi,
          ),
          const SizedBox(height: 16),
          Text(
            '绑定后可在后端配置对应平台的授权接口，同步个人收藏与游戏记录。'
            '演示模式仅在本机保存账号标识。',
            style: TextStyle(color: Colors.grey[600], height: 1.5),
          ),
        ],
      ),
    );
  }

  Future<void> _saveBgg() async {
    final auth = context.read<AuthProvider>();
    final username = _bggController.text.trim();
    if (username.isEmpty) return;
    setState(() => _savingBgg = true);
    try {
      final collection = await BggService().getUserCollection(username);
      final saved = await auth.linkBggAccount(
        username,
        null,
        syncedGameIds: collection.map((game) => game.id).toList(),
      );
      if (!saved) throw StateError(auth.error ?? '账号绑定失败');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('BGG 账号已绑定，同步 ${collection.length} 款收藏')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error'.replaceFirst('Bad state: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _savingBgg = false);
    }
  }

  Future<void> _saveJishi() async {
    final userId = _jishiController.text.trim();
    if (userId.isEmpty) return;
    setState(() => _savingJishi = true);
    try {
      final auth = context.read<AuthProvider>();
      final saved = await auth.linkJishiAccount(userId, null);
      if (!saved) throw StateError(auth.error ?? '账号绑定失败');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('集石账号已绑定')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error'.replaceFirst('Bad state: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _savingJishi = false);
    }
  }

  @override
  void dispose() {
    _bggController.dispose();
    _jishiController.dispose();
    super.dispose();
  }
}

class _AccountSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final String status;
  final TextEditingController controller;
  final String hintText;
  final bool saving;
  final VoidCallback onSave;

  const _AccountSection({
    required this.icon,
    required this.title,
    required this.status,
    required this.controller,
    required this.hintText,
    required this.saving,
    required this.onSave,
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
                Icon(icon, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text(status, style: TextStyle(color: Colors.grey[600])),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: InputDecoration(hintText: hintText),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: saving ? null : onSave,
                icon: saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.link),
                label: const Text('绑定'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
