import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../config/theme.dart';
import '../../models/store.dart';
import '../../providers/auth_provider.dart';
import '../../providers/store_provider.dart';
import 'session_screen.dart';

class CheckinScreen extends StatefulWidget {
  final Store store;

  const CheckinScreen({super.key, required this.store});

  @override
  State<CheckinScreen> createState() => _CheckinScreenState();
}

class _CheckinScreenState extends State<CheckinScreen> {
  final TextEditingController _codeController = TextEditingController();
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('到店签到')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.qr_code_scanner,
              size: 100,
              color: AppTheme.primaryColor,
            ),
            const SizedBox(height: 24),
            Text(
              widget.store.name,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              '扫描门店二维码或输入签到码',
              style: TextStyle(color: Colors.grey[600]),
            ),
            if (AppConfig.useDemoMode) ...[
              const SizedBox(height: 8),
              Text(
                '演示签到码：${AppConfig.demoCheckinCode}',
                style: TextStyle(color: AppTheme.primaryColor, fontSize: 14),
              ),
            ],
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _quickDemoCheckin,
                icon: const Icon(Icons.flash_on),
                label: const Text('演示快速签到'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('或输入签到码', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 12),
            TextField(
              controller: _codeController,
              decoration: const InputDecoration(
                hintText: '请输入签到码',
                prefixIcon: Icon(Icons.confirmation_number),
              ),
              keyboardType: TextInputType.text,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _isLoading ? null : _submitCode,
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('确认签到'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _quickDemoCheckin() {
    _codeController.text = AppConfig.demoCheckinCode;
    _submitCode();
  }

  Future<void> _submitCode() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入签到码')),
      );
      return;
    }

    if (AppConfig.useDemoMode && code != AppConfig.demoCheckinCode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('签到码错误，演示码为 8888')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final storeProvider = Provider.of<StoreProvider>(context, listen: false);
    final userId = auth.user?.id ?? AppConfig.demoUserId;

    await storeProvider.selectStore(widget.store.id);
    final availableSeat = storeProvider.seats
        .where((s) => s.status == 'available')
        .toList();

    final session = await storeProvider.startSession(
      userId: userId,
      storeId: widget.store.id,
      seatId: availableSeat.isNotEmpty ? availableSeat.first.id : null,
      people: 2,
    );

    setState(() => _isLoading = false);

    if (!mounted) return;

    if (session == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(storeProvider.error ?? '签到失败')),
      );
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => SessionScreen(store: widget.store, session: session),
      ),
    );
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }
}
