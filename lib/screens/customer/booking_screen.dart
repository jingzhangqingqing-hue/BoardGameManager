import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../config/theme.dart';
import '../../models/store.dart';
import '../../providers/auth_provider.dart';
import '../../providers/store_provider.dart';

class BookingScreen extends StatefulWidget {
  final Store store;

  const BookingScreen({super.key, required this.store});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  DateTime _selectedDate = DateTime.now();
  String _selectedTime = '20:00';
  int _people = 2;
  int _durationMinutes = 120;
  String? _selectedSeatId;

  final List<String> _timeSlots = [
    '10:00',
    '11:00',
    '12:00',
    '13:00',
    '14:00',
    '15:00',
    '16:00',
    '17:00',
    '18:00',
    '19:00',
    '20:00',
    '21:00',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final nextHour = now.hour + 1;
    if (nextHour > 21) {
      _selectedDate = now.add(const Duration(days: 1));
      _selectedTime = '10:00';
    } else if (nextHour < 10) {
      _selectedTime = '10:00';
    } else {
      _selectedTime = '${nextHour.toString().padLeft(2, '0')}:00';
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = Provider.of<StoreProvider>(context, listen: false);
      await provider.selectStore(widget.store.id);
      if (!mounted) return;
      final seats = provider.seats.where((seat) => seat.capacity >= _people);
      if (seats.isNotEmpty) {
        setState(() => _selectedSeatId = seats.first.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('预约座位')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.store, color: AppTheme.primaryColor),
                title: Text(widget.store.name),
                subtitle: Text(widget.store.address),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              '选择日期',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 80,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: 7,
                itemBuilder: (context, index) {
                  final date = DateTime.now().add(Duration(days: index));
                  final isSelected =
                      date.day == _selectedDate.day &&
                      date.month == _selectedDate.month;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () => setState(() => _selectedDate = date),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 60,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.primaryColor
                              : Colors.grey[100],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              ['日', '一', '二', '三', '四', '五', '六'][date.weekday %
                                  7],
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${date.day}',
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : AppTheme.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              '选择时间',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _timeSlots.map((time) {
                final isSelected = time == _selectedTime;
                return InkWell(
                  onTap: () => setState(() => _selectedTime = time),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.primaryColor
                          : Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      time,
                      style: TextStyle(
                        color: isSelected ? Colors.white : AppTheme.textPrimary,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            const Text(
              '人数',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                IconButton(
                  onPressed: _people > 1
                      ? () => setState(() => _people--)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                  color: AppTheme.primaryColor,
                ),
                Container(
                  width: 60,
                  alignment: Alignment.center,
                  child: Text(
                    '$_people人',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _people < 10
                      ? () {
                          setState(() {
                            _people++;
                            Seat? selectedSeat;
                            for (final seat
                                in context.read<StoreProvider>().seats) {
                              if (seat.id == _selectedSeatId) {
                                selectedSeat = seat;
                                break;
                              }
                            }
                            if (selectedSeat != null &&
                                selectedSeat.capacity < _people) {
                              _selectedSeatId = null;
                            }
                          });
                        }
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                  color: AppTheme.primaryColor,
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              '预计时长',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 60, label: Text('1 小时')),
                ButtonSegment(value: 120, label: Text('2 小时')),
                ButtonSegment(value: 180, label: Text('3 小时')),
              ],
              selected: {_durationMinutes},
              onSelectionChanged: (values) {
                setState(() => _durationMinutes = values.first);
              },
            ),
            const SizedBox(height: 24),
            const Text(
              '选择座位',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Consumer<StoreProvider>(
              builder: (context, provider, _) {
                final seats = provider.seats
                    .where((seat) => seat.capacity >= _people)
                    .toList();
                if (seats.isEmpty) {
                  return const Text('当前没有符合人数要求的座位');
                }
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: seats.map((seat) {
                    return ChoiceChip(
                      label: Text('${seat.name} · ${seat.capacity}人桌'),
                      selected: _selectedSeatId == seat.id,
                      onSelected: (_) {
                        setState(() => _selectedSeatId = seat.id);
                      },
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _confirmBooking,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('确认预约'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmBooking() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final storeProvider = Provider.of<StoreProvider>(context, listen: false);
    final userId = auth.user?.id ?? AppConfig.demoUserId;

    final booking = Booking(
      id: '',
      userId: userId,
      storeId: widget.store.id,
      seatId: _selectedSeatId,
      date: _selectedDate,
      time: _selectedTime,
      people: _people,
      durationMinutes: _durationMinutes,
    );

    final result = await storeProvider.createBooking(booking);
    if (!mounted) return;

    if (result == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(storeProvider.error ?? '预约失败')));
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('预约成功'),
        content: Text(
          '您已成功预约 $_selectedTime\n'
          '日期：${_selectedDate.month}/${_selectedDate.day}\n'
          '人数：$_people 人\n'
          '座位：${_seatName(result.seatId)}\n'
          '时长：${_durationMinutes ~/ 60} 小时',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  String _seatName(String? seatId) {
    final seats = context.read<StoreProvider>().seats;
    for (final seat in seats) {
      if (seat.id == seatId) return seat.name;
    }
    return '待分配';
  }
}
