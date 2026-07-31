import 'model_parsing.dart';

class User {
  final String id;
  final String? phone;
  final String? wechatOpenid;
  final String? name;
  final String memberLevel;
  final String role;
  final List<String> storeIds;
  final LinkedAccounts? linkedAccounts;

  User({
    required this.id,
    this.phone,
    this.wechatOpenid,
    this.name,
    this.memberLevel = 'normal',
    this.role = 'customer',
    this.storeIds = const [],
    this.linkedAccounts,
  });

  factory User.fromMap(Map<String, dynamic> map, String id) {
    return User(
      id: id,
      phone: map['phone'],
      wechatOpenid: map['wechatOpenid'],
      name: map['name'],
      memberLevel: map['memberLevel'] ?? 'normal',
      role: map['role'] ?? 'customer',
      storeIds: List<String>.from(map['storeIds'] ?? const []),
      linkedAccounts: map['linkedAccounts'] != null
          ? LinkedAccounts.fromMap(map['linkedAccounts'])
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'phone': phone,
      'wechatOpenid': wechatOpenid,
      'name': name,
      'memberLevel': memberLevel,
      'role': role,
      'linkedAccounts': linkedAccounts?.toMap(),
    };
  }
}

class LinkedAccounts {
  final BggAccount? bgg;
  final JishiAccount? jishi;

  LinkedAccounts({this.bgg, this.jishi});

  factory LinkedAccounts.fromMap(Map<String, dynamic> map) {
    return LinkedAccounts(
      bgg: map['bgg'] != null ? BggAccount.fromMap(map['bgg']) : null,
      jishi: map['jishi'] != null ? JishiAccount.fromMap(map['jishi']) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {'bgg': bgg?.toMap(), 'jishi': jishi?.toMap()};
  }
}

class BggAccount {
  final String username;
  final String? oauthToken;
  final bool syncEnabled;
  final DateTime? lastSyncedAt;
  final List<String> syncedGameIds;

  BggAccount({
    required this.username,
    this.oauthToken,
    this.syncEnabled = true,
    this.lastSyncedAt,
    this.syncedGameIds = const [],
  });

  factory BggAccount.fromMap(Map<String, dynamic> map) {
    return BggAccount(
      username: map['username'],
      oauthToken: map['oauthToken'],
      syncEnabled: map['syncEnabled'] ?? true,
      lastSyncedAt: optionalDateTime(map['lastSyncedAt']),
      syncedGameIds: List<String>.from(map['syncedGameIds'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'username': username,
      'oauthToken': oauthToken,
      'syncEnabled': syncEnabled,
      'lastSyncedAt': lastSyncedAt,
      'syncedGameIds': syncedGameIds,
    };
  }
}

class JishiAccount {
  final String userId;
  final String? oauthToken;
  final bool syncEnabled;
  final DateTime? lastSyncedAt;

  JishiAccount({
    required this.userId,
    this.oauthToken,
    this.syncEnabled = true,
    this.lastSyncedAt,
  });

  factory JishiAccount.fromMap(Map<String, dynamic> map) {
    return JishiAccount(
      userId: map['userId'],
      oauthToken: map['oauthToken'],
      syncEnabled: map['syncEnabled'] ?? true,
      lastSyncedAt: optionalDateTime(map['lastSyncedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'oauthToken': oauthToken,
      'syncEnabled': syncEnabled,
      'lastSyncedAt': lastSyncedAt,
    };
  }
}
