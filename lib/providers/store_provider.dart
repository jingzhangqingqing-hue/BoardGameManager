import 'package:flutter/foundation.dart';
import '../models/store.dart';
import '../services/store_service.dart';

class StoreProvider extends ChangeNotifier {
  StoreService? _storeService;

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

  StoreProvider() {
    _storeService = StoreService();
  }

  Future<void> loadStores() async {
    if (_storeService == null) return;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _stores = await _storeService!.getStores();
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> selectStore(String storeId) async {
    if (_storeService == null) return;
    _isLoading = true;
    notifyListeners();

    try {
      _currentStore = await _storeService!.getStore(storeId);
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
    if (_storeService == null) return;
    try {
      _seats = await _storeService!.getSeats(storeId);
    } catch (e) {
      _error = e.toString();
    }
    notifyListeners();
  }

  Future<void> loadActiveSessions(String storeId) async {
    if (_storeService == null) return;
    try {
      _activeSessions = await _storeService!.getActiveSessions(storeId);
    } catch (e) {
      _error = e.toString();
    }
    notifyListeners();
  }

  Future<void> updateSeatStatus(String seatId, String status) async {
    if (_storeService == null) return;
    try {
      await _storeService!.updateSeatStatus(seatId, status);
      final index = _seats.indexWhere((s) => s.id == seatId);
      if (index != -1) {
        _seats[index] = Seat(
          id: _seats[index].id,
          storeId: _seats[index].storeId,
          name: _seats[index].name,
          capacity: _seats[index].capacity,
          status: status,
        );
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<Session?> startSession({
    required String userId,
    required String storeId,
    String? seatId,
    required int people,
  }) async {
    if (_storeService == null) return null;
    try {
      final session = Session(
        id: '',
        userId: userId,
        storeId: storeId,
        seatId: seatId,
        startTime: DateTime.now(),
        people: people,
      );
      final newSession = await _storeService!.createSession(session);
      _activeSessions.add(newSession);
      notifyListeners();
      return newSession;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<void> endSession(String sessionId, double fee) async {
    if (_storeService == null) return;
    try {
      await _storeService!.endSession(sessionId, fee);
      _activeSessions.removeWhere((s) => s.id == sessionId);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<List<Booking>> getBookings(String storeId) async {
    if (_storeService == null) return [];
    return await _storeService!.getBookings(storeId);
  }

  Future<Booking?> createBooking(Booking booking) async {
    if (_storeService == null) return null;
    try {
      return await _storeService!.createBooking(booking);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  Future<void> cancelBooking(String bookingId) async {
    if (_storeService == null) return;
    try {
      await _storeService!.cancelBooking(bookingId);
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }
}