import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  User? _user;
  bool _isLoading = false;
  String? _error;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _user != null;

  Future<void> signInAsGuest() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _user = await _authService.signInAsGuest();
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

  Future<void> updateProfile(Map<String, dynamic> data) async {
    if (_user == null) return;

    try {
      await _authService.updateUser(_user!.id, data);
      _user = await _authService.getCurrentUser();
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<void> linkBggAccount(String username, String? oauthToken) async {
    if (_user == null) return;

    final linkedAccounts = _user!.linkedAccounts ?? LinkedAccounts();
    final newLinkedAccounts = LinkedAccounts(
      bgg: BggAccount(username: username, oauthToken: oauthToken),
      jishi: linkedAccounts.jishi,
    );

    await updateProfile({
      'linkedAccounts': newLinkedAccounts.toMap(),
    });
  }

  Future<void> linkJishiAccount(String userId, String? oauthToken) async {
    if (_user == null) return;

    final linkedAccounts = _user!.linkedAccounts ?? LinkedAccounts();
    final newLinkedAccounts = LinkedAccounts(
      bgg: linkedAccounts.bgg,
      jishi: JishiAccount(userId: userId, oauthToken: oauthToken),
    );

    await updateProfile({
      'linkedAccounts': newLinkedAccounts.toMap(),
    });
  }
}
