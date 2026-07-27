import 'package:flutter/foundation.dart';
import '../models/store.dart';
import '../services/store_service.dart';

class StoreProvider extends ChangeNotifier {
  final StoreService _storeService = StoreService();

  List<Store> _stores = [];
  Store? _currentStore;
  List<Seat> _seats = [];
  List<Session> _activeSessions = [];
  bool _isLoading = false;
  String? _error;

  List<Store> get stores => _stores;
  Store? get currentStore => _currentStore;
  List<Seat> get seats => _seats;
  List<Session> get activeSessions => _activeSessions;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadStores() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _stores = await _storeService.getStores();
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> selectStore(String storeId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _currentStore = await _storeService.getStore(storeId);
      if (_currentStore != null) {
        await loadSeats(storeId);
        await loadActiveSessions(storeId);
      }
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadSeats(String storeId) async {
    try {
      _seats = await _storeService.getSeats(storeId);
    } catch (e) {
      _error = e.toString();
    }
    notifyListeners();
  }

  Future<void> loadActiveSessions(String storeId) async {
    try {
      _activeSessions = await _storeService.getActiveSessions(storeId);
    } catch (e) {
      _error = e.toString();
    }
    notifyListeners();
  }

  Future<void> updateSeatStatus(String seatId, String status) async {
    try {
      await _storeService.updateSeatStatus(seatId, status);
      final index = _seats.indexWhere((s) => s.id == seatId);
      if (index != -1) {
        _seats[index] = _seats[index].copyWith(status: status);
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<bool> setStoreCheckinCode(String checkinCode) async {
    final storeId = _currentStore?.id;
    if (storeId == null) {
      _error = '请先选择门店';
      notifyListeners();
      return false;
    }
    try {
      _error = null;
      await _storeService.setStoreCheckinCode(storeId, checkinCode);
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<Session?> startSession({
    required String userId,
    required String storeId,
    String? seatId,
    required int people,
    required String checkinCode,
  }) async {
    try {
      _error = null;
      final session = Session(
        id: '',
        userId: userId,
        storeId: storeId,
        seatId: seatId,
        startTime: DateTime.now(),
        people: people,
      );
      final newSession = await _storeService.createSession(
        session,
        checkinCode: checkinCode,
      );
      _activeSessions.add(newSession);
      if (seatId != null) {
        final index = _seats.indexWhere((seat) => seat.id == seatId);
        if (index != -1) {
          _seats[index] = _seats[index].copyWith(status: 'occupied');
        }
      }
      notifyListeners();
      return newSession;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<Session?> endSession(String sessionId, double fee) async {
    try {
      _error = null;
      Session? session;
      for (final item in _activeSessions) {
        if (item.id == sessionId) {
          session = item;
          break;
        }
      }
      final completed = await _storeService.endSession(sessionId, fee);
      _activeSessions.removeWhere((s) => s.id == sessionId);
      final seatId = completed.seatId ?? session?.seatId;
      if (seatId != null) {
        final seatIndex = _seats.indexWhere((seat) => seat.id == seatId);
        if (seatIndex != -1) {
          _seats[seatIndex] = _seats[seatIndex].copyWith(status: 'available');
        }
      }
      notifyListeners();
      return completed;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<List<Booking>> getBookings(String storeId) async {
    return _storeService.getBookings(storeId);
  }

  Future<Booking?> createBooking(Booking booking) async {
    try {
      _error = null;
      return await _storeService.createBooking(booking);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<void> cancelBooking(String bookingId) async {
    try {
      await _storeService.cancelBooking(bookingId);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<Booking?> getCheckInBooking(String userId, String storeId) {
    return _storeService.getCheckInBooking(userId, storeId);
  }

  Future<void> updateBookingStatus(String bookingId, String status) async {
    try {
      await _storeService.updateBookingStatus(bookingId, status);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }
}
