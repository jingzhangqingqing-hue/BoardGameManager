import 'package:http/http.dart' as http;
import '../models/game.dart';

class BggService {
  static const String baseUrl = 'https://boardgamegeek.com/XMLAPI2';
  static const Duration cacheDuration = Duration(days: 7);

  final Map<String, _CachedGame> _cache = {};

  Future<GameDetail?> getGameDetails(String bggId) async {
    // Check cache first
    final cached = _cache[bggId];
    if (cached != null && DateTime.now().difference(cached.timestamp) < cacheDuration) {
      return cached.game;
    }

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/game?id=$bggId'),
      );

      if (response.statusCode != 200) return null;

      final xmlData = response.body;
      final game = _parseBggXml(xmlData, bggId);

      if (game != null) {
        _cache[bggId] = _CachedGame(game, DateTime.now());
      }

      return game;
    } catch (e) {
      return null;
    }
  }

  Future<List<GameDetail>> searchGames(String query, {int limit = 10}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/search?query=${Uri.encodeComponent(query)}&type=boardgame'),
      );

      if (response.statusCode != 200) return [];

      final xmlData = response.body;
      return _parseSearchResults(xmlData, limit);
    } catch (e) {
      return [];
    }
  }

  GameDetail? _parseBggXml(String xml, String bggId) {
    // Simple XML parsing - in production use xml package
    try {
      // Extract name
      final nameMatch = RegExp(r'<name type="primary">([^<]+)</name>').firstMatch(xml);
      if (nameMatch == null) return null;
      final name = nameMatch.group(1) ?? '';

      // Extract description (truncated)
      final descMatch = RegExp(r'<description>([^<]+)</description>').firstMatch(xml);
      final description = descMatch?.group(1)?.replaceAll('&nbsp;', ' ').replaceAll('&#10;', '\n');

      // Extract image
      final imageMatch = RegExp(r'<image>([^<]+)</image>').firstMatch(xml);
      final imageUrl = imageMatch?.group(1);

      // Extract year published
      final yearMatch = RegExp(r'<yearpublished>(\d+)</yearpublished>').firstMatch(xml);
      final yearPublished = yearMatch != null ? int.tryParse(yearMatch.group(1) ?? '') : null;

      // Extract min/max players
      final minPlayersMatch = RegExp(r'<minplayers>(\d+)</minplayers>').firstMatch(xml);
      final maxPlayersMatch = RegExp(r'<maxplayers>(\d+)</maxplayers>').firstMatch(xml);
      final minPlayers = minPlayersMatch != null ? int.tryParse(minPlayersMatch.group(1) ?? '') : null;
      final maxPlayers = maxPlayersMatch != null ? int.tryParse(maxPlayersMatch.group(1) ?? '') : null;

      // Extract play time
      final playTimeMatch = RegExp(r'<playingtime>(\d+)</playingtime>').firstMatch(xml);
      final playTime = playTimeMatch != null ? int.tryParse(playTimeMatch.group(1) ?? '') : null;

      // Extract complexity (averageweight)
      final complexityMatch = RegExp(r'<averageweight>([\d.]+)</averageweight>').firstMatch(xml);
      final complexity = complexityMatch != null ? double.tryParse(complexityMatch.group(1) ?? '') : null;

      // Extract rating
      final ratingMatch = RegExp(r'<averagevalue>([\d.]+)</averagevalue>').firstMatch(xml);
      final rating = ratingMatch != null ? double.tryParse(ratingMatch.group(1) ?? '') : null;

      // Extract categories
      final categories = <String>[];
      final catMatches = RegExp(r'<name type="boardgamecategory">([^<]+)</name>').allMatches(xml);
      for (final match in catMatches) {
        final cat = match.group(1);
        if (cat != null) categories.add(cat);
      }

      // Extract mechanics
      final mechanics = <String>[];
      final mechMatches = RegExp(r'<name type="boardgamemechanic">([^<]+)</name>').allMatches(xml);
      for (final match in mechMatches) {
        final mech = match.group(1);
        if (mech != null) mechanics.add(mech);
      }

      return GameDetail(
        id: bggId,
        bggId: bggId,
        name: name,
        description: description?.substring(0, description.length.clamp(0, 2000)),
        imageUrl: imageUrl,
        minPlayers: minPlayers,
        maxPlayers: maxPlayers,
        playTime: playTime,
        complexity: complexity,
        rating: rating,
        categories: categories,
        mechanics: mechanics,
        scoringTypes: _getDefaultScoringTypes(),
        lastSyncedAt: DateTime.now(),
      );
    } catch (e) {
      return null;
    }
  }

  List<GameDetail> _parseSearchResults(String xml, int limit) {
    final results = <GameDetail>[];

    try {
      final idMatches = RegExp(r'<item type="boardgame" id="(\d+)">').allMatches(xml);
      int count = 0;

      for (final match in idMatches) {
        final id = match.group(1);
        if (id != null) {
          // Extract name from this item
          final itemStart = match.start;
          final itemEnd = xml.indexOf('</item>', itemStart);
          final itemXml = xml.substring(itemStart, itemEnd > 0 ? itemEnd + 6 : xml.length);

          final nameMatch = RegExp(r'<name type="primary">([^<]+)</name>').firstMatch(itemXml);
          final name = nameMatch?.group(1) ?? 'Unknown';

          results.add(GameDetail(
            id: id,
            bggId: id,
            name: name,
          ));

          count++;
          if (count >= limit) break;
        }
      }
    } catch (e) {
      // Return what we have
    }

    return results;
  }

  List<ScoringType> _getDefaultScoringTypes() {
    return [
      ScoringType(
        type: 'score',
        label: '积分制',
        fields: [
          ScoringField(key: 'points', label: '得分', type: 'number'),
        ],
      ),
      ScoringType(
        type: 'winloss',
        label: '胜负制',
        fields: [
          ScoringField(key: 'result', label: '结果', type: 'select', options: ['胜利', '失败']),
        ],
      ),
      ScoringType(
        type: 'role',
        label: '身份制',
        fields: [
          ScoringField(key: 'role', label: '身份', type: 'text'),
          ScoringField(key: 'result', label: '结果', type: 'select', options: ['胜利', '失败']),
          ScoringField(key: 'points', label: '得分', type: 'number'),
        ],
      ),
    ];
  }
}

class _CachedGame {
  final GameDetail game;
  final DateTime timestamp;

  _CachedGame(this.game, this.timestamp);
}