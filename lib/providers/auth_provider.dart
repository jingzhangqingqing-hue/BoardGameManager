import 'package:flutter/foundation.dart';
import '../config/app_config.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  User? _user;
  bool _isLoading = false;
  String? _error;

  AuthProvider() {
    if (AppConfig.useFirebase) {
      _isLoading = true;
      _restoreCurrentUser();
    }
  }

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _user != null;

  Future<void> _restoreCurrentUser() async {
    try {
      _user = await _authService.getCurrentUser();
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> signInAsGuest({String role = 'customer'}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _user = await _authService.signInAsGuest(role: role);
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> signInWithPhone(String phone) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _user = await _authService.signInWithPhone(phone);
      _isLoading = false;
      notifyListeners();
      return _user != null;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> requestPhoneCode(String phone) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _authService.requestPhoneCode(phone);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> verifyPhoneCode(String code) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _user = await _authService.verifyPhoneCode(code);
      _isLoading = false;
      notifyListeners();
      return _user != null;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signInWithWechat(String openid) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _user = await _authService.signInWithWechat(openid);
      _isLoading = false;
      notifyListeners();
      return _user != null;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _user = null;
    notifyListeners();
  }

  Future<bool> updateProfile(Map<String, dynamic> data) async {
    if (_user == null) return false;

    try {
      _error = null;
      await _authService.updateUser(_user!.id, data);
      _user = await _authService.getCurrentUser();
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> linkBggAccount(
    String username,
    String? oauthToken, {
    bool syncEnabled = true,
    List<String> syncedGameIds = const [],
  }) async {
    if (_user == null) return false;

    final linkedAccounts = _user!.linkedAccounts ?? LinkedAccounts();
    final newLinkedAccounts = LinkedAccounts(
      bgg: BggAccount(
        username: username,
        oauthToken: oauthToken,
        syncEnabled: syncEnabled,
        lastSyncedAt: DateTime.now(),
        syncedGameIds: syncedGameIds,
      ),
      jishi: linkedAccounts.jishi,
    );

    return updateProfile({'linkedAccounts': newLinkedAccounts.toMap()});
  }

  Future<bool> linkJishiAccount(
    String userId,
    String? oauthToken, {
    bool syncEnabled = true,
  }) async {
    if (_user == null) return false;

    final linkedAccounts = _user!.linkedAccounts ?? LinkedAccounts();
    final newLinkedAccounts = LinkedAccounts(
      bgg: linkedAccounts.bgg,
      jishi: JishiAccount(
        userId: userId,
        oauthToken: oauthToken,
        syncEnabled: syncEnabled,
        lastSyncedAt: DateTime.now(),
      ),
    );

    return updateProfile({'linkedAccounts': newLinkedAccounts.toMap()});
  }
}
