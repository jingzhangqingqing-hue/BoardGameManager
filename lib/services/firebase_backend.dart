import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../config/app_config.dart';

class FirebaseBackend {
  const FirebaseBackend._();

  static FirebaseApp? _app;

  static void configure(FirebaseApp app) {
    _app = app;
  }

  static FirebaseApp get app {
    _ensureEnabled();
    final configured = _app;
    if (configured == null) {
      throw StateError('Firebase 后端尚未初始化');
    }
    return configured;
  }

  static FirebaseAuth get auth {
    return FirebaseAuth.instanceFor(app: app);
  }

  static FirebaseFirestore get firestore {
    return FirebaseFirestore.instanceFor(app: app);
  }

  static FirebaseFunctions get functions {
    return FirebaseFunctions.instanceFor(
      app: app,
      region: AppConfig.functionsRegion,
    );
  }

  static String get currentUid {
    final uid = auth.currentUser?.uid;
    if (uid == null) {
      throw StateError('请先登录');
    }
    return uid;
  }

  static Future<bool> canManageStore(String storeId) async {
    final user = auth.currentUser;
    if (user == null) return false;
    final claims = (await user.getIdTokenResult()).claims ?? const {};
    if (claims['role'] == 'admin') return true;
    final storeIds = (claims['storeIds'] as List?)?.whereType<String>();
    return claims['role'] == 'staff' && (storeIds?.contains(storeId) ?? false);
  }

  static Future<Map<String, dynamic>> call(
    String name,
    Map<String, dynamic> payload,
  ) async {
    try {
      final result = await functions.httpsCallable(name).call(payload);
      final data = result.data;
      if (data == null) return const {};
      if (data is! Map) {
        throw StateError('云函数 $name 返回了无法识别的数据');
      }
      return Map<String, dynamic>.from(data);
    } on FirebaseFunctionsException catch (error) {
      throw StateError(error.message ?? _messageForCode(error.code));
    }
  }

  static Never throwReadable(Object error) {
    if (error is FirebaseException) {
      throw StateError(error.message ?? error.code);
    }
    throw error;
  }

  static void _ensureEnabled() {
    if (!AppConfig.useFirebase) {
      throw StateError('当前未启用 Firebase 后端');
    }
  }

  static String _messageForCode(String code) {
    return switch (code) {
      'unauthenticated' => '请先登录',
      'permission-denied' => '当前账号没有执行该操作的权限',
      'not-found' => '请求的数据不存在',
      'already-exists' => '记录已经存在',
      'failed-precondition' => '当前状态不允许执行该操作',
      'resource-exhausted' => '库存不足或服务繁忙',
      'invalid-argument' => '提交的数据不正确',
      _ => '云端操作失败，请稍后重试',
    };
  }
}
