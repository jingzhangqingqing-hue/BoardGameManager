import '../data/demo_repository.dart';
import '../models/store.dart';

/// Store operations — demo backend only until Firebase is configured.
class StoreService {
  Future<List<Store>> getStores() async {
    final repo = DemoRepository.instance..ensureSeeded();
    return List.from(repo.stores);
  }

  Future<Store?> getStore(String storeId) async {
    final repo = DemoRepository.instance..ensureSeeded();
    try {
      return repo.stores.firstWhere((s) => s.id == storeId);
    } catch (_) {
      return null;
    }
  }

  Future<List<Seat>> getSeats(String storeId) async {
    final repo = DemoRepository.instance..ensureSeeded();
    return repo.seats.where((s) => s.storeId == storeId).toList();
  }

  Future<Seat?> getSeat(String seatId) async {
    final repo = DemoRepository.instance..ensureSeeded();
    try {
      return repo.seats.firstWhere((s) => s.id == seatId);
    } catch (_) {
      return null;
    }
  }

  Future<void> updateSeatStatus(String seatId, String status) async {
    final repo = DemoRepository.instance..ensureSeeded();
    final index = repo.seats.indexWhere((s) => s.id == seatId);
    if (index == -1) return;
    final old = repo.seats[index];
    repo.seats[index] = Seat(
      id: old.id,
      storeId: old.storeId,
      name: old.name,
      capacity: old.capacity,
      status: status,
    );
  }

  Future<List<Session>> getActiveSessions(String storeId) async {
    final repo = DemoRepository.instance..ensureSeeded();
    return repo.sessions
        .where((s) => s.storeId == storeId && s.status == 'active')
        .toList();
  }

  Future<Session> createSession(Session session) async {
    final repo = DemoRepository.instance..ensureSeeded();
    final id = repo.nextId('session');
    final newSession = Session(
      id: id,
      userId: session.userId,
      storeId: session.storeId,
      seatId: session.seatId,
      startTime: session.startTime,
      endTime: session.endTime,
      people: session.people,
      fee: session.fee,
      status: session.status,
    );
    repo.sessions.add(newSession);
    if (session.seatId != null) {
      await updateSeatStatus(session.seatId!, 'occupied');
    }
    return newSession;
  }

  Future<void> endSession(String sessionId, double fee) async {
    final repo = DemoRepository.instance..ensureSeeded();
    final index = repo.sessions.indexWhere((s) => s.id == sessionId);
    if (index == -1) return;
    final old = repo.sessions[index];
    repo.sessions[index] = Session(
      id: old.id,
      userId: old.userId,
      storeId: old.storeId,
      seatId: old.seatId,
      startTime: old.startTime,
      endTime: DateTime.now(),
      people: old.people,
      fee: fee,
      status: 'completed',
    );
    if (old.seatId != null) {
      await updateSeatStatus(old.seatId!, 'available');
    }
  }

  Future<List<Booking>> getBookings(String storeId) async {
    final repo = DemoRepository.instance..ensureSeeded();
    return repo.bookings
        .where((b) => b.storeId == storeId && b.status == 'pending')
        .toList();
  }

  Future<List<Booking>> getUserBookings(String userId) async {
    final repo = DemoRepository.instance..ensureSeeded();
    return repo.bookings.where((b) => b.userId == userId).toList();
  }

  Future<Booking> createBooking(Booking booking) async {
    final repo = DemoRepository.instance..ensureSeeded();
    final id = repo.nextId('booking');
    final newBooking = Booking(
      id: id,
      userId: booking.userId,
      storeId: booking.storeId,
      seatId: booking.seatId,
      date: booking.date,
      time: booking.time,
      people: booking.people,
      status: booking.status,
    );
    repo.bookings.add(newBooking);
    return newBooking;
  }

  Future<void> cancelBooking(String bookingId) async {
    final repo = DemoRepository.instance..ensureSeeded();
    final index = repo.bookings.indexWhere((b) => b.id == bookingId);
    if (index == -1) return;
    final old = repo.bookings[index];
    repo.bookings[index] = Booking(
      id: old.id,
      userId: old.userId,
      storeId: old.storeId,
      seatId: old.seatId,
      date: old.date,
      time: old.time,
      people: old.people,
      status: 'cancelled',
    );
  }
}
