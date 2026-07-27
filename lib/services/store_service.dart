import '../config/app_config.dart';
import '../data/demo_repository.dart';
import '../data/firestore_store_repository.dart';
import '../models/store.dart';

class StoreService {
  final FirestoreStoreRepository _firebase = FirestoreStoreRepository();

  Future<List<Store>> getStores() async {
    if (AppConfig.useFirebase) return _firebase.getStores();
    final repo = DemoRepository.instance..ensureSeeded();
    return List.from(repo.stores);
  }

  Future<Store?> getStore(String storeId) async {
    if (AppConfig.useFirebase) return _firebase.getStore(storeId);
    final repo = DemoRepository.instance..ensureSeeded();
    try {
      return repo.stores.firstWhere((s) => s.id == storeId);
    } catch (_) {
      return null;
    }
  }

  Future<List<Seat>> getSeats(String storeId) async {
    if (AppConfig.useFirebase) return _firebase.getSeats(storeId);
    final repo = DemoRepository.instance..ensureSeeded();
    return repo.seats.where((s) => s.storeId == storeId).toList();
  }

  Future<Seat?> getSeat(String seatId) async {
    if (AppConfig.useFirebase) return _firebase.getSeat(seatId);
    final repo = DemoRepository.instance..ensureSeeded();
    try {
      return repo.seats.firstWhere((s) => s.id == seatId);
    } catch (_) {
      return null;
    }
  }

  Future<void> updateSeatStatus(String seatId, String status) async {
    if (AppConfig.useFirebase) {
      await _firebase.updateSeatStatus(seatId, status);
      return;
    }
    final repo = DemoRepository.instance..ensureSeeded();
    final index = repo.seats.indexWhere((s) => s.id == seatId);
    if (index == -1) return;
    repo.seats[index] = repo.seats[index].copyWith(status: status);
  }

  Future<void> setStoreCheckinCode(String storeId, String checkinCode) async {
    if (!AppConfig.useFirebase) {
      throw StateError('演示模式签到码固定为 ${AppConfig.demoCheckinCode}');
    }
    await _firebase.setStoreCheckinCode(storeId, checkinCode);
  }

  Future<List<Session>> getActiveSessions(String storeId) async {
    if (AppConfig.useFirebase) return _firebase.getActiveSessions(storeId);
    final repo = DemoRepository.instance..ensureSeeded();
    return repo.sessions
        .where((s) => s.storeId == storeId && s.status == 'active')
        .toList();
  }

  Future<Session> createSession(
    Session session, {
    String checkinCode = AppConfig.demoCheckinCode,
  }) async {
    if (AppConfig.useFirebase) {
      return _firebase.createSession(session, checkinCode: checkinCode);
    }
    if (checkinCode != AppConfig.demoCheckinCode) {
      throw StateError('签到码错误');
    }
    final repo = DemoRepository.instance..ensureSeeded();
    final existingSession = repo.sessions.where(
      (item) =>
          item.userId == session.userId &&
          item.storeId == session.storeId &&
          item.status == 'active',
    );
    if (existingSession.isNotEmpty) {
      throw StateError('该用户在本门店已有进行中的消费');
    }
    if (session.seatId == null) {
      throw StateError('当前没有可用座位');
    }
    final seat = await getSeat(session.seatId!);
    if (seat == null || seat.storeId != session.storeId) {
      throw StateError('座位不存在');
    }
    if (seat.capacity < session.people) {
      throw StateError('该座位最多容纳 ${seat.capacity} 人');
    }
    if (seat.status == 'occupied') {
      throw StateError('该座位当前已被占用');
    }
    if (seat.status == 'booked') {
      final now = DateTime.now();
      final belongsToUser = repo.bookings.any(
        (booking) =>
            booking.userId == session.userId &&
            booking.storeId == session.storeId &&
            booking.seatId == session.seatId &&
            booking.date.year == now.year &&
            booking.date.month == now.month &&
            booking.date.day == now.day &&
            (booking.status == 'pending' || booking.status == 'confirmed'),
      );
      if (!belongsToUser) {
        throw StateError('该座位已为其他顾客预留');
      }
    }

    final id = repo.nextId('session');
    final newSession = session.copyWith(id: id);
    repo.sessions.add(newSession);
    await updateSeatStatus(session.seatId!, 'occupied');
    return newSession;
  }

  Future<Session> endSession(String sessionId, double fee) async {
    if (AppConfig.useFirebase) {
      return _firebase.endSession(sessionId);
    }
    final repo = DemoRepository.instance..ensureSeeded();
    final index = repo.sessions.indexWhere((s) => s.id == sessionId);
    if (index == -1) throw StateError('消费会话不存在');
    final old = repo.sessions[index];
    final completed = old.copyWith(
      endTime: DateTime.now(),
      fee: fee,
      status: 'completed',
    );
    repo.sessions[index] = completed;
    if (old.seatId != null) {
      await updateSeatStatus(old.seatId!, 'available');
    }
    return completed;
  }

  Future<List<Booking>> getBookings(String storeId) async {
    if (AppConfig.useFirebase) return _firebase.getBookings(storeId);
    final repo = DemoRepository.instance..ensureSeeded();
    final bookings = repo.bookings
        .where(
          (b) =>
              b.storeId == storeId &&
              (b.status == 'pending' || b.status == 'confirmed'),
        )
        .toList();
    bookings.sort((a, b) => a.startAt.compareTo(b.startAt));
    return bookings;
  }

  Future<List<Booking>> getUserBookings(String userId) async {
    if (AppConfig.useFirebase) return _firebase.getUserBookings(userId);
    final repo = DemoRepository.instance..ensureSeeded();
    final bookings = repo.bookings.where((b) => b.userId == userId).toList();
    bookings.sort((a, b) => b.startAt.compareTo(a.startAt));
    return bookings;
  }

  Future<Booking> createBooking(Booking booking) async {
    if (AppConfig.useFirebase) return _firebase.createBooking(booking);
    final repo = DemoRepository.instance..ensureSeeded();
    if (booking.seatId == null) {
      throw StateError('请选择座位');
    }
    final seat = await getSeat(booking.seatId!);
    if (seat == null || seat.storeId != booking.storeId) {
      throw StateError('座位不存在');
    }
    if (seat.capacity < booking.people) {
      throw StateError('该座位最多容纳 ${seat.capacity} 人');
    }
    if (booking.startAt.isBefore(DateTime.now())) {
      throw StateError('不能预约已经过去的时间');
    }
    final hasConflict = repo.bookings.any((existing) {
      if (existing.seatId != booking.seatId ||
          existing.status == 'cancelled' ||
          existing.status == 'completed') {
        return false;
      }
      return booking.startAt.isBefore(existing.endAt) &&
          booking.endAt.isAfter(existing.startAt);
    });
    if (hasConflict) {
      throw StateError('该座位在所选时段已被预约');
    }

    final id = repo.nextId('booking');
    final newBooking = booking.copyWith(id: id);
    repo.bookings.add(newBooking);
    return newBooking;
  }

  Future<Booking?> getCheckInBooking(String userId, String storeId) async {
    if (AppConfig.useFirebase) {
      return _firebase.getCheckInBooking(userId, storeId);
    }
    final repo = DemoRepository.instance..ensureSeeded();
    final now = DateTime.now();
    final candidates = repo.bookings.where((booking) {
      final sameDay =
          booking.date.year == now.year &&
          booking.date.month == now.month &&
          booking.date.day == now.day;
      return booking.userId == userId &&
          booking.storeId == storeId &&
          sameDay &&
          (booking.status == 'pending' || booking.status == 'confirmed');
    }).toList()..sort((a, b) => a.startAt.compareTo(b.startAt));
    return candidates.isEmpty ? null : candidates.first;
  }

  Future<void> updateBookingStatus(String bookingId, String status) async {
    if (AppConfig.useFirebase) {
      await _firebase.updateBookingStatus(bookingId, status);
      return;
    }
    final repo = DemoRepository.instance..ensureSeeded();
    final index = repo.bookings.indexWhere((b) => b.id == bookingId);
    if (index == -1) return;
    repo.bookings[index] = repo.bookings[index].copyWith(status: status);
  }

  Future<void> cancelBooking(String bookingId) async {
    if (AppConfig.useFirebase) {
      await _firebase.cancelBooking(bookingId);
      return;
    }
    final repo = DemoRepository.instance..ensureSeeded();
    final index = repo.bookings.indexWhere((b) => b.id == bookingId);
    if (index == -1) return;
    repo.bookings[index] = repo.bookings[index].copyWith(status: 'cancelled');
  }
}
