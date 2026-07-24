class User {
  final String id;
  final String? phone;
  final String? wechatOpenid;
  final String? name;
  final String memberLevel;
  final LinkedAccounts? linkedAccounts;

  User({
    required this.id,
    this.phone,
    this.wechatOpenid,
    this.name,
    this.memberLevel = 'normal',
    this.linkedAccounts,
  });

  factory User.fromMap(Map<String, dynamic> map, String id) {
    return User(
      id: id,
      phone: map['phone'],
      wechatOpenid: map['wechatOpenid'],
      name: map['name'],
      memberLevel: map['memberLevel'] ?? 'normal',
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
    return {
      'bgg': bgg?.toMap(),
      'jishi': jishi?.toMap(),
    };
  }
}

class BggAccount {
  final String username;
  final String? oauthToken;

  BggAccount({required this.username, this.oauthToken});

  factory BggAccount.fromMap(Map<String, dynamic> map) {
    return BggAccount(
      username: map['username'],
      oauthToken: map['oauthToken'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'username': username,
      'oauthToken': oauthToken,
    };
  }
}

class JishiAccount {
  final String userId;
  final String? oauthToken;

  JishiAccount({required this.userId, this.oauthToken});

  factory JishiAccount.fromMap(Map<String, dynamic> map) {
    return JishiAccount(
      userId: map['userId'],
      oauthToken: map['oauthToken'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'oauthToken': oauthToken,
    };
  }
}