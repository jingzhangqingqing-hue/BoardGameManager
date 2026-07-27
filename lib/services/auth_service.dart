import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../data/demo_repository.dart';
import '../models/user.dart' as models;
import 'firebase_backend.dart';

class AuthService {
  ConfirmationResult? _webConfirmation;
  String? _verificationId;
  int? _resendToken;

  Future<models.User?> signInWithPhone(String phone) async {
    if (AppConfig.useFirebase) {
      throw StateError('Firebase 手机号登录需要先获取并填写短信验证码');
    }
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
    if (AppConfig.useFirebase) {
      if (role != 'customer') {
        throw StateError('管理端不允许使用游客身份登录');
      }
      final credential = await FirebaseBackend.auth.signInAnonymously();
      return _loadOrCreateFirebaseUser(credential.user);
    }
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
    if (AppConfig.useFirebase) {
      final result = await FirebaseBackend.call('signInWithWechat', {
        'authorizationCode': openid,
      });
      final token = result['customToken'] as String?;
      if (token == null || token.isEmpty) {
        throw StateError('微信登录服务没有返回有效凭证');
      }
      final credential = await FirebaseBackend.auth.signInWithCustomToken(
        token,
      );
      return _loadOrCreateFirebaseUser(credential.user);
    }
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
    if (AppConfig.useFirebase) {
      return _loadOrCreateFirebaseUser(FirebaseBackend.auth.currentUser);
    }
    final repo = DemoRepository.instance..ensureSeeded();
    return repo.currentUser;
  }

  Future<void> signOut() async {
    if (AppConfig.useFirebase) {
      await FirebaseBackend.auth.signOut();
      return;
    }
    DemoRepository.instance.currentUser = null;
  }

  Future<void> updateUser(String userId, Map<String, dynamic> data) async {
    if (AppConfig.useFirebase) {
      if (FirebaseBackend.currentUid != userId) {
        throw StateError('不能修改其他用户的资料');
      }
      final safeData = <String, dynamic>{};
      if (data.containsKey('name')) {
        safeData['name'] = data['name'];
      }
      if (data['linkedAccounts'] is Map) {
        safeData['linkedAccounts'] = _withoutTokens(
          Map<String, dynamic>.from(data['linkedAccounts'] as Map),
        );
      }
      if (safeData.isNotEmpty) {
        safeData['updatedAt'] = FieldValue.serverTimestamp();
        await FirebaseBackend.firestore
            .collection('users')
            .doc(userId)
            .update(safeData);
      }
      return;
    }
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
      storeIds: current.storeIds,
      linkedAccounts: data['linkedAccounts'] != null
          ? models.LinkedAccounts.fromMap(
              data['linkedAccounts'] as Map<String, dynamic>,
            )
          : current.linkedAccounts,
    );
  }

  Stream<models.User?> get authStateChanges {
    if (AppConfig.useFirebase) {
      return FirebaseBackend.auth.authStateChanges().asyncMap(
        _loadOrCreateFirebaseUser,
      );
    }
    return Stream.value(DemoRepository.instance.currentUser);
  }

  Future<void> requestPhoneCode(String phone) async {
    if (!AppConfig.useFirebase) return;
    final normalized = phone.startsWith('+') ? phone : '+86$phone';

    if (kIsWeb) {
      _webConfirmation = await FirebaseBackend.auth.signInWithPhoneNumber(
        normalized,
      );
      return;
    }

    final completer = Completer<void>();
    await FirebaseBackend.auth.verifyPhoneNumber(
      phoneNumber: normalized,
      forceResendingToken: _resendToken,
      verificationCompleted: (credential) async {
        try {
          final result = await FirebaseBackend.auth.signInWithCredential(
            credential,
          );
          await _loadOrCreateFirebaseUser(result.user);
          if (!completer.isCompleted) completer.complete();
        } catch (error, stackTrace) {
          if (!completer.isCompleted) {
            completer.completeError(error, stackTrace);
          }
        }
      },
      verificationFailed: (error) {
        if (!completer.isCompleted) completer.completeError(error);
      },
      codeSent: (verificationId, resendToken) {
        _verificationId = verificationId;
        _resendToken = resendToken;
        if (!completer.isCompleted) completer.complete();
      },
      codeAutoRetrievalTimeout: (verificationId) {
        _verificationId = verificationId;
        if (!completer.isCompleted) completer.complete();
      },
    );
    await completer.future;
  }

  Future<models.User?> verifyPhoneCode(String code) async {
    if (!AppConfig.useFirebase) {
      throw StateError('演示模式不需要短信验证码');
    }

    UserCredential credential;
    if (kIsWeb) {
      final confirmation = _webConfirmation;
      if (confirmation == null) {
        throw StateError('请先获取短信验证码');
      }
      credential = await confirmation.confirm(code);
    } else {
      final verificationId = _verificationId;
      if (verificationId == null) {
        throw StateError('请先获取短信验证码');
      }
      credential = await FirebaseBackend.auth.signInWithCredential(
        PhoneAuthProvider.credential(
          verificationId: verificationId,
          smsCode: code,
        ),
      );
    }
    return _loadOrCreateFirebaseUser(credential.user);
  }

  Future<models.User?> _loadOrCreateFirebaseUser(User? firebaseUser) async {
    if (firebaseUser == null) return null;

    final token = await firebaseUser.getIdTokenResult();
    final claimedRole = token.claims?['role'];
    final role = claimedRole == 'admin' || claimedRole == 'staff'
        ? claimedRole as String
        : 'customer';
    final storeIds =
        (token.claims?['storeIds'] as List?)?.whereType<String>().toList() ??
        const <String>[];
    final reference = FirebaseBackend.firestore
        .collection('users')
        .doc(firebaseUser.uid);
    final snapshot = await reference.get();

    if (!snapshot.exists) {
      final created = models.User(
        id: firebaseUser.uid,
        phone: firebaseUser.phoneNumber,
        name:
            firebaseUser.displayName ??
            (firebaseUser.isAnonymous ? '游客' : null),
        role: role,
        storeIds: storeIds,
      );
      await reference.set({
        ...created.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return created;
    }

    final user = models.User.fromMap(snapshot.data()!, snapshot.id);
    return models.User(
      id: user.id,
      phone: firebaseUser.phoneNumber ?? user.phone,
      wechatOpenid: user.wechatOpenid,
      name: user.name,
      memberLevel: user.memberLevel,
      role: role,
      storeIds: storeIds,
      linkedAccounts: user.linkedAccounts,
    );
  }

  Map<String, dynamic> _withoutTokens(Map<String, dynamic> accounts) {
    final sanitized = <String, dynamic>{};
    for (final entry in accounts.entries) {
      if (entry.value is Map) {
        final account = Map<String, dynamic>.from(entry.value as Map)
          ..remove('oauthToken')
          ..remove('accessToken')
          ..remove('refreshToken');
        sanitized[entry.key] = account;
      }
    }
    return sanitized;
  }
}
