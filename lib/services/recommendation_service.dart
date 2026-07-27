import 'package:cloud_firestore/cloud_firestore.dart';

import '../config/app_config.dart';
import '../models/game.dart';
import 'firebase_backend.dart';

class RecommendationService {
  // Default weights for matching algorithm
  static const Map<String, double> defaultWeights = {
    'playerCount': 0.25,
    'gameType': 0.20,
    'duration': 0.20,
    'beginnerFriendly': 0.15,
    'styleMatch': 0.20,
  };

  // Game type mapping
  static const Map<String, List<String>> gameTypeTags = {
    'strategy': [
      'strategy',
      'strategy games',
      'territory control',
      'area control',
    ],
    'party': ['party', 'family', 'fun', 'social'],
    'rpg': ['rpg', 'role playing', 'cooperative', 'team game'],
    'detective': ['detective', 'mystery', 'hidden roles', 'traitor'],
    'family': ['family', 'children', 'kids', 'beginner friendly'],
  };

  // Style mapping
  static const Map<String, List<String>> styleTags = {
    'engine': ['engine building', 'card draft', 'deck building'],
    'card': ['card draft', 'deck building', 'hand management'],
    'auction': ['auction', 'bidding', 'negotiation'],
    'talk': ['party', 'social', 'bluffing', 'hidden roles'],
    'cooperative': ['cooperative', 'team', 'semi-cooperative'],
    'competitive': ['competitive', 'confrontation', 'war game'],
  };

  // Duration mapping in minutes
  static const Map<int, String> durationTags = {
    30: 'short',
    60: 'medium',
    120: 'long',
  };

  /// Calculate match score for a game based on user answers
  double calculateMatchScore(
    GameDetail game,
    RecommendationAnswer answers, {
    Map<String, double>? weights,
  }) {
    final w = weights ?? defaultWeights;

    double score = 0;

    // Player count match (0-1)
    final playerScore = _calculatePlayerCountScore(
      game.minPlayers ?? 0,
      game.maxPlayers ?? 0,
      answers.playerCount,
    );
    score += w['playerCount']! * playerScore;

    // Game type match (0-1)
    final typeScore = _calculateTypeScore(game.categories, answers.gameType);
    score += w['gameType']! * typeScore;

    // Duration match (0-1)
    final durationScore = _calculateDurationScore(
      game.playTime ?? 60,
      answers.duration,
    );
    score += w['duration']! * durationScore;

    // Beginner friendly match (0-1)
    final beginnerScore = _calculateBeginnerScore(
      game.complexity ?? 3.0,
      answers.beginnerLevel,
    );
    score += w['beginnerFriendly']! * beginnerScore;

    // Style match (0-1)
    final styleScore = _calculateStyleScore(
      game.mechanics,
      answers.stylePreference,
    );
    score += w['styleMatch']! * styleScore;

    return score;
  }

  double _calculatePlayerCountScore(int min, int maxPlayers, int target) {
    if (target < min) return 0;
    if (target > maxPlayers) {
      // Slight penalty for too many players, but not zero
      final score = 1 - (target - maxPlayers) * 0.1;
      return score.clamp(0.0, 1.0);
    }
    // Perfect fit
    if (target >= min && target <= maxPlayers) return 1;
    return 0;
  }

  double _calculateTypeScore(List<String> categories, String userType) {
    if (categories.isEmpty) return 0.5;

    final targetTags = gameTypeTags[userType] ?? [];
    int matches = 0;

    for (final tag in targetTags) {
      for (final cat in categories) {
        if (cat.toLowerCase().contains(tag.toLowerCase())) {
          matches++;
          break;
        }
      }
    }

    if (targetTags.isEmpty) return 0.5;
    return matches / targetTags.length;
  }

  double _calculateDurationScore(int gameDuration, int userDuration) {
    // Allow 20% variance
    final diff = (gameDuration - userDuration).abs();
    final maxDiff = userDuration * 0.2;

    if (diff <= maxDiff) return 1;
    final double val = 1 - (diff - maxDiff) / userDuration;
    return val < 0 ? 0 : val;
  }

  double _calculateBeginnerScore(double complexity, String beginnerLevel) {
    switch (beginnerLevel) {
      case 'all_experienced':
        return complexity >= 3.5 ? 1.0 : complexity / 3.5;
      case 'has_beginner':
        return complexity <= 3.0 ? 1.0 : 1 - (complexity - 3.0) / 2;
      case 'mixed':
        return complexity <= 3.5 ? 1.0 : 1 - (complexity - 3.5) / 1.5;
      default:
        return 0.5;
    }
  }

  double _calculateStyleScore(List<String> mechanics, String stylePreference) {
    if (mechanics.isEmpty) return 0.5;

    final targetTags = styleTags[stylePreference] ?? [];
    int matches = 0;

    for (final tag in targetTags) {
      for (final mech in mechanics) {
        if (mech.toLowerCase().contains(tag.toLowerCase())) {
          matches++;
          break;
        }
      }
    }

    if (targetTags.isEmpty) return 0.5;
    return matches / targetTags.length;
  }

  /// Recommend top N games from a list
  List<GameDetail> recommendGames(
    List<GameDetail> games,
    RecommendationAnswer answers, {
    int topN = 3,
    Map<String, double>? weights,
  }) {
    final scored = games.map((game) {
      return {
        'game': game,
        'score': calculateMatchScore(game, answers, weights: weights),
      };
    }).toList();

    // Sort by score descending
    scored.sort(
      (a, b) => (b['score'] as double).compareTo(a['score'] as double),
    );

    // Return top N
    return scored.take(topN).map((e) => e['game'] as GameDetail).toList();
  }

  Future<void> saveAnswer(RecommendationAnswer answer) async {
    if (!AppConfig.useFirebase) return;
    final userId = FirebaseBackend.currentUid;
    final reference = FirebaseBackend.firestore
        .collection('recommendation_answers')
        .doc();
    await reference.set({
      ...answer.toMap(),
      'userId': userId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
