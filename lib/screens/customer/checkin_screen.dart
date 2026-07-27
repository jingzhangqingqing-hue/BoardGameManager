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
  bool _isPreparing = true;
  Booking? _booking;
  int _people = 2;
  String? _selectedSeatId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepareCheckIn());
  }

  Future<void> _prepareCheckIn() async {
    final auth = context.read<AuthProvider>();
    final provider = context.read<StoreProvider>();
    final userId = auth.user?.id ?? AppConfig.demoUserId;
    await provider.selectStore(widget.store.id);
    final booking = await provider.getCheckInBooking(userId, widget.store.id);
    if (!mounted) return;
    final availableSeats = provider.seats.where((seat) {
      if (booking?.seatId == seat.id) return seat.status != 'occupied';
      return seat.status == 'available';
    }).toList();
    setState(() {
      _booking = booking;
      _people = booking?.people ?? 2;
      _selectedSeatId =
          booking?.seatId ??
          (availableSeats.isEmpty ? null : availableSeats.first.id);
      _isPreparing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('到店签到')),
      body: _isPreparing
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.qr_code_scanner,
                    size: 100,
                    color: AppTheme.primaryColor,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    widget.store.name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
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
                      style: TextStyle(
                        color: AppTheme.primaryColor,
                        fontSize: 14,
                      ),
                    ),
                  ],
                  if (_booking != null) ...[
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.successColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '已找到今日预约：${_booking!.time} · '
                        '${_booking!.people} 人',
                        style: const TextStyle(color: AppTheme.successColor),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '到店人数',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _booking == null && _people > 1
                            ? () => setState(() => _people--)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      SizedBox(width: 42, child: Text('$_people 人')),
                      IconButton(
                        onPressed: _booking == null && _people < 10
                            ? () => setState(() => _people++)
                            : null,
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '座位',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Consumer<StoreProvider>(
                    builder: (context, provider, _) {
                      final seats = provider.seats
                          .where(
                            (seat) =>
                                seat.capacity >= _people &&
                                (_booking?.seatId == seat.id
                                    ? seat.status != 'occupied'
                                    : seat.status == 'available'),
                          )
                          .toList();
                      if (seats.isEmpty) {
                        return const Align(
                          alignment: Alignment.centerLeft,
                          child: Text('当前没有可用座位'),
                        );
                      }
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: seats.map((seat) {
                            return ChoiceChip(
                              label: Text('${seat.name} · ${seat.capacity}人桌'),
                              selected: _selectedSeatId == seat.id,
                              onSelected: _booking == null
                                  ? (_) => setState(
                                      () => _selectedSeatId = seat.id,
                                    )
                                  : null,
                            );
                          }).toList(),
                        ),
                      );
                    },
                  ),
                  if (AppConfig.useDemoMode) ...[
                    const SizedBox(height: 28),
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
                  ],
                  const SizedBox(height: 16),
                  Text(
                    AppConfig.useDemoMode ? '或输入签到码' : '输入门店签到码',
                    style: const TextStyle(color: Colors.grey),
                  ),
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('请输入签到码')));
      return;
    }

    if (AppConfig.useDemoMode && code != AppConfig.demoCheckinCode) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('签到码错误，演示码为 8888')));
      return;
    }

    setState(() => _isLoading = true);

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final storeProvider = Provider.of<StoreProvider>(context, listen: false);
    final userId = auth.user?.id ?? AppConfig.demoUserId;

    final session = await storeProvider.startSession(
      userId: userId,
      storeId: widget.store.id,
      seatId: _selectedSeatId,
      people: _people,
      checkinCode: code,
    );

    if (mounted) setState(() => _isLoading = false);

    if (!mounted) return;

    if (session == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(storeProvider.error ?? '签到失败')));
      return;
    }

    if (_booking != null && AppConfig.useDemoMode) {
      await storeProvider.updateBookingStatus(_booking!.id, 'checked_in');
    }
    if (!mounted) return;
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
