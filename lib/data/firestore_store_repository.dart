import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/store.dart';
import '../services/firebase_backend.dart';

class FirestoreStoreRepository {
  FirebaseFirestore get _db => FirebaseBackend.firestore;

  Future<List<Store>> getStores() async {
    try {
      final snapshot = await _db.collection('stores').orderBy('name').get();
      return snapshot.docs
          .map((doc) => Store.fromMap(doc.data(), doc.id))
          .toList();
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<Store?> getStore(String storeId) async {
    try {
      final snapshot = await _db.collection('stores').doc(storeId).get();
      final data = snapshot.data();
      return data == null ? null : Store.fromMap(data, snapshot.id);
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<List<Seat>> getSeats(String storeId) async {
    try {
      final snapshot = await _db
          .collection('seats')
          .where('storeId', isEqualTo: storeId)
          .get();
      final seats = snapshot.docs
          .map((doc) => Seat.fromMap(doc.data(), doc.id))
          .toList();
      seats.sort((a, b) => a.name.compareTo(b.name));
      return seats;
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<Seat?> getSeat(String seatId) async {
    try {
      final snapshot = await _db.collection('seats').doc(seatId).get();
      final data = snapshot.data();
      return data == null ? null : Seat.fromMap(data, snapshot.id);
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<void> updateSeatStatus(String seatId, String status) async {
    try {
      await _db.collection('seats').doc(seatId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<void> setStoreCheckinCode(String storeId, String checkinCode) async {
    await FirebaseBackend.call('setStoreCheckinCode', {
      'storeId': storeId,
      'checkinCode': checkinCode,
    });
  }

  Future<List<Session>> getActiveSessions(String storeId) async {
    try {
      Query<Map<String, dynamic>> query = _db
          .collection('sessions')
          .where('storeId', isEqualTo: storeId)
          .where('status', isEqualTo: 'active');
      if (!await FirebaseBackend.canManageStore(storeId)) {
        query = query.where('userId', isEqualTo: FirebaseBackend.currentUid);
      }
      final snapshot = await query.get();
      final sessions = snapshot.docs
          .map((doc) => Session.fromMap(doc.data(), doc.id))
          .toList();
      sessions.sort((a, b) => b.startTime.compareTo(a.startTime));
      return sessions;
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<Session> createSession(
    Session session, {
    required String checkinCode,
  }) async {
    final result = await FirebaseBackend.call('checkIn', {
      'storeId': session.storeId,
      'seatId': session.seatId,
      'people': session.people,
      'checkinCode': checkinCode,
    });
    final data = _map(result['session'], '签到结果');
    return Session.fromMap(data, data['id'] as String? ?? '');
  }

  Future<Session> endSession(String sessionId) async {
    final result = await FirebaseBackend.call('closeSession', {
      'sessionId': sessionId,
    });
    final data = _map(result['session'], '结算结果');
    return Session.fromMap(data, data['id'] as String? ?? '');
  }

  Future<List<Booking>> getBookings(String storeId) async {
    try {
      Query<Map<String, dynamic>> query = _db
          .collection('bookings')
          .where('storeId', isEqualTo: storeId);
      if (!await FirebaseBackend.canManageStore(storeId)) {
        query = query.where('userId', isEqualTo: FirebaseBackend.currentUid);
      }
      final snapshot = await query.get();
      final bookings = snapshot.docs
          .map((doc) => Booking.fromMap(doc.data(), doc.id))
          .where(
            (booking) =>
                booking.status == 'pending' || booking.status == 'confirmed',
          )
          .toList();
      bookings.sort((a, b) => a.startAt.compareTo(b.startAt));
      return bookings;
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<List<Booking>> getUserBookings(String userId) async {
    try {
      final snapshot = await _db
          .collection('bookings')
          .where('userId', isEqualTo: userId)
          .get();
      final bookings = snapshot.docs
          .map((doc) => Booking.fromMap(doc.data(), doc.id))
          .toList();
      bookings.sort((a, b) => b.startAt.compareTo(a.startAt));
      return bookings;
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<Booking> createBooking(Booking booking) async {
    final result = await FirebaseBackend.call('reserveSeat', {
      'storeId': booking.storeId,
      'seatId': booking.seatId,
      'date': booking.date.toIso8601String(),
      'startAt': booking.startAt.toUtc().toIso8601String(),
      'endAt': booking.endAt.toUtc().toIso8601String(),
      'time': booking.time,
      'people': booking.people,
      'durationMinutes': booking.durationMinutes,
    });
    final data = _map(result['booking'], '预约结果');
    return Booking.fromMap(data, data['id'] as String? ?? '');
  }

  Future<Booking?> getCheckInBooking(String userId, String storeId) async {
    final bookings = await getUserBookings(userId);
    final now = DateTime.now();
    final matches = bookings.where((booking) {
      final sameDay =
          booking.date.year == now.year &&
          booking.date.month == now.month &&
          booking.date.day == now.day;
      return booking.storeId == storeId &&
          sameDay &&
          (booking.status == 'pending' || booking.status == 'confirmed');
    }).toList()..sort((a, b) => a.startAt.compareTo(b.startAt));
    return matches.isEmpty ? null : matches.first;
  }

  Future<void> updateBookingStatus(String bookingId, String status) async {
    try {
      await _db.collection('bookings').doc(bookingId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      FirebaseBackend.throwReadable(error);
    }
  }

  Future<void> cancelBooking(String bookingId) async {
    await updateBookingStatus(bookingId, 'cancelled');
  }

  Map<String, dynamic> _map(dynamic value, String label) {
    if (value is Map) return Map<String, dynamic>.from(value);
    throw StateError('$label格式不正确');
  }
}
