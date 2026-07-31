import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

import '../config/app_config.dart';
import '../models/game.dart';
import 'firebase_backend.dart';

class BggService {
  static const String baseUrl = 'https://boardgamegeek.com/xmlapi2';
  static const Duration cacheDuration = Duration(days: 7);

  static final Map<String, _CachedGame> _cache = {};

  Future<GameDetail?> getGameDetails(String bggId) async {
    final cached = _cache[bggId];
    if (cached != null &&
        DateTime.now().difference(cached.timestamp) < cacheDuration) {
      return cached.game;
    }

    try {
      final response = await _request('thing', {'id': bggId, 'stats': '1'});
      if (response.statusCode != 200) return null;
      final document = XmlDocument.parse(response.body);
      final items = document.findAllElements('item');
      if (items.isEmpty) return null;
      final game = _parseThing(items.first, bggId);
      _cache[bggId] = _CachedGame(game, DateTime.now());
      return game;
    } catch (_) {
      return null;
    }
  }

  Future<List<GameDetail>> searchGames(String query, {int limit = 10}) async {
    try {
      final response = await _request('search', {
        'query': query,
        'type': 'boardgame',
      });
      if (response.statusCode != 200) return [];
      final document = XmlDocument.parse(response.body);
      return document.findAllElements('item').take(limit).map((item) {
        final id = item.getAttribute('id') ?? '';
        return GameDetail(
          id: id,
          bggId: id,
          name: _valueOf(item, 'name') ?? 'Unknown',
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<GameDetail>> getUserCollection(
    String username, {
    int maxRetries = 3,
  }) async {
    final parameters = {
      'username': username,
      'subtype': 'boardgame',
      'excludesubtype': 'boardgameexpansion',
      'own': '1',
    };

    for (var attempt = 0; attempt < maxRetries; attempt++) {
      try {
        final response = await _request('collection', parameters);
        if (response.statusCode == 202) {
          await Future<void>.delayed(const Duration(seconds: 5));
          continue;
        }
        if (response.statusCode != 200) return [];
        final document = XmlDocument.parse(response.body);
        return document.findAllElements('item').map((item) {
          final id = item.getAttribute('objectid') ?? '';
          final name = item.getElement('name')?.innerText.trim() ?? 'Unknown';
          return GameDetail(id: id, bggId: id, name: name);
        }).toList();
      } catch (_) {
        return [];
      }
    }
    return [];
  }

  Future<_BggResponse> _request(
    String endpoint,
    Map<String, String> parameters,
  ) async {
    if (AppConfig.useFirebase) {
      final result = await FirebaseBackend.call('fetchBggXml', {
        'endpoint': endpoint,
        'parameters': parameters,
      });
      return _BggResponse(
        statusCode: (result['status'] as num? ?? 500).toInt(),
        body: result['body'] as String? ?? '',
      );
    }
    final uri = Uri.parse(
      '$baseUrl/$endpoint',
    ).replace(queryParameters: parameters);
    final response = await http.get(uri);
    return _BggResponse(statusCode: response.statusCode, body: response.body);
  }

  GameDetail _parseThing(XmlElement item, String bggId) {
    final categories = item
        .findElements('link')
        .where((link) => link.getAttribute('type') == 'boardgamecategory')
        .map((link) => link.getAttribute('value') ?? '')
        .where((value) => value.isNotEmpty)
        .toList();
    final mechanics = item
        .findElements('link')
        .where((link) => link.getAttribute('type') == 'boardgamemechanic')
        .map((link) => link.getAttribute('value') ?? '')
        .where((value) => value.isNotEmpty)
        .toList();
    final ratings = item.findAllElements('ratings');
    final ratingRoot = ratings.isEmpty ? null : ratings.first;

    return GameDetail(
      id: bggId,
      bggId: bggId,
      name: _primaryName(item),
      description: item.getElement('description')?.innerText.trim(),
      imageUrl: item.getElement('image')?.innerText.trim(),
      minPlayers: _intValue(item, 'minplayers'),
      maxPlayers: _intValue(item, 'maxplayers'),
      playTime: _intValue(item, 'playingtime'),
      complexity: _doubleElementValue(ratingRoot, 'averageweight'),
      rating: _doubleElementValue(ratingRoot, 'average'),
      categories: categories,
      mechanics: mechanics,
      scoringTypes: _defaultScoringTypes,
      lastSyncedAt: DateTime.now(),
    );
  }

  String _primaryName(XmlElement item) {
    for (final name in item.findElements('name')) {
      if (name.getAttribute('type') == 'primary') {
        return name.getAttribute('value') ?? 'Unknown';
      }
    }
    return 'Unknown';
  }

  String? _valueOf(XmlElement root, String elementName) {
    final element = root.getElement(elementName);
    return element?.getAttribute('value') ?? element?.innerText.trim();
  }

  int? _intValue(XmlElement root, String elementName) {
    return int.tryParse(_valueOf(root, elementName) ?? '');
  }

  double? _doubleElementValue(XmlElement? root, String elementName) {
    if (root == null) return null;
    return double.tryParse(_valueOf(root, elementName) ?? '');
  }

  static final List<ScoringType> _defaultScoringTypes = [
    ScoringType(
      type: 'score',
      label: '积分制',
      fields: [ScoringField(key: 'points', label: '得分', type: 'number')],
    ),
    ScoringType(
      type: 'winloss',
      label: '胜负制',
      fields: [
        ScoringField(
          key: 'result',
          label: '结果',
          type: 'select',
          options: ['胜利', '失败'],
        ),
      ],
    ),
    ScoringType(
      type: 'role',
      label: '身份制',
      fields: [
        ScoringField(key: 'role', label: '身份', type: 'text'),
        ScoringField(
          key: 'result',
          label: '结果',
          type: 'select',
          options: ['胜利', '失败'],
        ),
      ],
    ),
  ];
}

class _CachedGame {
  final GameDetail game;
  final DateTime timestamp;

  const _CachedGame(this.game, this.timestamp);
}

class _BggResponse {
  final int statusCode;
  final String body;

  const _BggResponse({required this.statusCode, required this.body});
}
