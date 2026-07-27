import '../config/app_config.dart';
import '../data/demo_repository.dart';
import '../models/user.dart' as models;

/// Auth — demo backend only until Firebase is configured.
class AuthService {
  Future<models.User?> signInWithPhone(String phone) async {
    final repo = DemoRepository.instance..ensureSeeded();
    repo.currentUser = models.User(
      id: AppConfig.demoUserId,
      phone: phone,
      name: '用户${phone.length > 4 ? phone.substring(phone.length - 4) : phone}',
      memberLevel: 'normal',
      role: 'customer',
    );
    return repo.currentUser;
  }

  Future<models.User?> signInAsGuest({String role = 'customer'}) async {
    final repo = DemoRepository.instance..ensureSeeded();
    repo.currentUser = models.User(
      id: AppConfig.demoUserId,
      phone: '13800000000',
      name: '演示用户',
      memberLevel: 'normal',
      role: role,
    );
    return repo.currentUser;
  }

  Future<models.User?> signInWithWechat(String openid) async {
    final repo = DemoRepository.instance..ensureSeeded();
    repo.currentUser = models.User(
      id: AppConfig.demoUserId,
      wechatOpenid: openid,
      name: '微信用户',
      memberLevel: 'normal',
      role: 'customer',
    );
    return repo.currentUser;
  }

  Future<models.User?> getCurrentUser() async {
    final repo = DemoRepository.instance..ensureSeeded();
    return repo.currentUser;
  }

  Future<void> signOut() async {
    DemoRepository.instance.currentUser = null;
  }

  Future<void> updateUser(String userId, Map<String, dynamic> data) async {
    final repo = DemoRepository.instance;
    final current = repo.currentUser;
    if (current == null || current.id != userId) return;
    repo.currentUser = models.User(
      id: current.id,
      phone: current.phone,
      wechatOpenid: current.wechatOpenid,
      name: data['name'] as String? ?? current.name,
      memberLevel: data['memberLevel'] as String? ?? current.memberLevel,
      role: data['role'] as String? ?? current.role,
      linkedAccounts: data['linkedAccounts'] != null
          ? models.LinkedAccounts.fromMap(
              data['linkedAccounts'] as Map<String, dynamic>,
            )
          : current.linkedAccounts,
    );
  }

  Stream<models.User?> get authStateChanges {
    return Stream.value(DemoRepository.instance.currentUser);
  }
}
