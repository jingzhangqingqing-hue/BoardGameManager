class Game {
  final String id;
  final String storeId;
  final String name;
  final String type;
  final int totalCount;
  final int availableCount;
  final String status;
  final String? bggId;
  final String? jishiId;
  final String? description;
  final String? imageUrl;

  Game({
    required this.id,
    required this.storeId,
    required this.name,
    this.type = 'boardgame',
    this.totalCount = 0,
    this.availableCount = 0,
    this.status = 'available',
    this.bggId,
    this.jishiId,
    this.description,
    this.imageUrl,
  });

  factory Game.fromMap(Map<String, dynamic> map, String id) {
    return Game(
      id: id,
      storeId: map['storeId'] ?? '',
      name: map['name'] ?? '',
      type: map['type'] ?? 'boardgame',
      totalCount: map['totalCount'] ?? 0,
      availableCount: map['availableCount'] ?? 0,
      status: map['status'] ?? 'available',
      bggId: map['bggId'],
      jishiId: map['jishiId'],
      description: map['description'],
      imageUrl: map['imageUrl'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'storeId': storeId,
      'name': name,
      'type': type,
      'totalCount': totalCount,
      'availableCount': availableCount,
      'status': status,
      'bggId': bggId,
      'jishiId': jishiId,
      'description': description,
      'imageUrl': imageUrl,
    };
  }
}

class GameDetail {
  final String id;
  final String? bggId;
  final String? jishiId;
  final String name;
  final String? description;
  final String? imageUrl;
  final int? minPlayers;
  final int? maxPlayers;
  final int? playTime;
  final double? complexity;
  final double? rating;
  final List<String> categories;
  final List<String> mechanics;
  final List<ScoringType> scoringTypes;
  final DateTime? lastSyncedAt;

  GameDetail({
    required this.id,
    this.bggId,
    this.jishiId,
    required this.name,
    this.description,
    this.imageUrl,
    this.minPlayers,
    this.maxPlayers,
    this.playTime,
    this.complexity,
    this.rating,
    this.categories = const [],
    this.mechanics = const [],
    this.scoringTypes = const [],
    this.lastSyncedAt,
  });

  factory GameDetail.fromMap(Map<String, dynamic> map, String id) {
    return GameDetail(
      id: id,
      bggId: map['bggId'],
      jishiId: map['jishiId'],
      name: map['name'] ?? '',
      description: map['description'],
      imageUrl: map['imageUrl'],
      minPlayers: map['minPlayers'],
      maxPlayers: map['maxPlayers'],
      playTime: map['playTime'],
      complexity: map['complexity']?.toDouble(),
      rating: map['rating']?.toDouble(),
      categories: List<String>.from(map['categories'] ?? []),
      mechanics: List<String>.from(map['mechanics'] ?? []),
      scoringTypes: (map['scoringTypes'] as List<dynamic>?)
              ?.map((e) => ScoringType.fromMap(e))
              .toList() ??
          [],
      lastSyncedAt: map['lastSyncedAt'] != null
          ? DateTime.parse(map['lastSyncedAt'])
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'bggId': bggId,
      'jishiId': jishiId,
      'name': name,
      'description': description,
      'imageUrl': imageUrl,
      'minPlayers': minPlayers,
      'maxPlayers': maxPlayers,
      'playTime': playTime,
      'complexity': complexity,
      'rating': rating,
      'categories': categories,
      'mechanics': mechanics,
      'scoringTypes': scoringTypes.map((e) => e.toMap()).toList(),
      'lastSyncedAt': lastSyncedAt?.toIso8601String(),
    };
  }

  String get playerRange {
    if (minPlayers == null && maxPlayers == null) return 'N/A';
    if (minPlayers == maxPlayers) return '$minPlayers人';
    return '$minPlayers-$maxPlayers人';
  }

  String get playTimeFormatted {
    if (playTime == null) return 'N/A';
    if (playTime! < 60) return '$playTime分钟';
    final hours = playTime! ~/ 60;
    final minutes = playTime! % 60;
    if (minutes == 0) return '${hours}小时';
    return '${hours}小时${minutes}分钟';
  }

  String get complexityLabel {
    if (complexity == null) return 'N/A';
    return complexity!.toStringAsFixed(1);
  }
}

class ScoringType {
  final String type;
  final String label;
  final List<ScoringField> fields;

  ScoringType({
    required this.type,
    required this.label,
    this.fields = const [],
  });

  factory ScoringType.fromMap(Map<String, dynamic> map) {
    return ScoringType(
      type: map['type'] ?? 'score',
      label: map['label'] ?? '积分制',
      fields: (map['fields'] as List<dynamic>?)
              ?.map((e) => ScoringField.fromMap(e))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'label': label,
      'fields': fields.map((e) => e.toMap()).toList(),
    };
  }
}

class ScoringField {
  final String key;
  final String label;
  final String type;
  final List<String>? options;

  ScoringField({
    required this.key,
    required this.label,
    this.type = 'number',
    this.options,
  });

  factory ScoringField.fromMap(Map<String, dynamic> map) {
    return ScoringField(
      key: map['key'] ?? '',
      label: map['label'] ?? '',
      type: map['type'] ?? 'number',
      options: map['options'] != null ? List<String>.from(map['options']) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'key': key,
      'label': label,
      'type': type,
      'options': options,
    };
  }
}

class GameRecord {
  final String id;
  final String sessionId;
  final String gameId;
  final String? gameName;
  final DateTime date;
  final int? duration;
  final String scoringType;
  final List<PlayerScore> scores;

  GameRecord({
    required this.id,
    required this.sessionId,
    required this.gameId,
    this.gameName,
    required this.date,
    this.duration,
    this.scoringType = 'score',
    this.scores = const [],
  });

  factory GameRecord.fromMap(Map<String, dynamic> map, String id) {
    return GameRecord(
      id: id,
      sessionId: map['sessionId'] ?? '',
      gameId: map['gameId'] ?? '',
      gameName: map['gameName'],
      date: map['date'] != null ? DateTime.parse(map['date']) : DateTime.now(),
      duration: map['duration'],
      scoringType: map['scoringType'] ?? 'score',
      scores: (map['scores'] as List<dynamic>?)
              ?.map((e) => PlayerScore.fromMap(e))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sessionId': sessionId,
      'gameId': gameId,
      'gameName': gameName,
      'date': date.toIso8601String(),
      'duration': duration,
      'scoringType': scoringType,
      'scores': scores.map((e) => e.toMap()).toList(),
    };
  }
}

class PlayerScore {
  final String oderId;
  final String? userName;
  final int score;
  final int rank;
  final Map<String, dynamic> details;

  PlayerScore({
    required this.oderId,
    this.userName,
    this.score = 0,
    this.rank = 0,
    this.details = const {},
  });

  factory PlayerScore.fromMap(Map<String, dynamic> map) {
    return PlayerScore(
      oderId: map['userId'] ?? '',
      userName: map['userName'],
      score: map['score'] ?? 0,
      rank: map['rank'] ?? 0,
      details: Map<String, dynamic>.from(map['details'] ?? {}),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': oderId,
      'userName': userName,
      'score': score,
      'rank': rank,
      'details': details,
    };
  }
}

class GameBorrow {
  final String id;
  final String oderId;
  final String gameId;
  final String? sessionId;
  final DateTime borrowTime;
  final DateTime? returnTime;
  final String status;

  GameBorrow({
    required this.id,
    required this.oderId,
    required this.gameId,
    this.sessionId,
    required this.borrowTime,
    this.returnTime,
    this.status = 'borrowed',
  });

  factory GameBorrow.fromMap(Map<String, dynamic> map, String id) {
    return GameBorrow(
      id: id,
      oderId: map['userId'] ?? '',
      gameId: map['gameId'] ?? '',
      sessionId: map['sessionId'],
      borrowTime: map['borrowTime'] != null
          ? DateTime.parse(map['borrowTime'])
          : DateTime.now(),
      returnTime:
          map['returnTime'] != null ? DateTime.parse(map['returnTime']) : null,
      status: map['status'] ?? 'borrowed',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': oderId,
      'gameId': gameId,
      'sessionId': sessionId,
      'borrowTime': borrowTime.toIso8601String(),
      'returnTime': returnTime?.toIso8601String(),
      'status': status,
    };
  }
}

class RecommendationAnswer {
  final String id;
  final String? oderId;
  final String storeId;
  final int playerCount;
  final String gameType;
  final int duration;
  final String beginnerLevel;
  final String stylePreference;
  final List<String> recommendedGameIds;
  final DateTime createdAt;

  RecommendationAnswer({
    required this.id,
    this.oderId,
    required this.storeId,
    required this.playerCount,
    required this.gameType,
    required this.duration,
    required this.beginnerLevel,
    required this.stylePreference,
    this.recommendedGameIds = const [],
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory RecommendationAnswer.fromMap(Map<String, dynamic> map, String id) {
    return RecommendationAnswer(
      id: id,
      oderId: map['userId'],
      storeId: map['storeId'] ?? '',
      playerCount: map['playerCount'] ?? 3,
      gameType: map['gameType'] ?? 'strategy',
      duration: map['duration'] ?? 60,
      beginnerLevel: map['beginnerLevel'] ?? 'mixed',
      stylePreference: map['stylePreference'] ?? 'strategy',
      recommendedGameIds:
          List<String>.from(map['recommendedGameIds'] ?? []),
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': oderId,
      'storeId': storeId,
      'playerCount': playerCount,
      'gameType': gameType,
      'duration': duration,
      'beginnerLevel': beginnerLevel,
      'stylePreference': stylePreference,
      'recommendedGameIds': recommendedGameIds,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}