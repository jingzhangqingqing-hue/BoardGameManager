import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../models/game.dart';
import '../../services/recommendation_service.dart';

class GameRecommendScreen extends StatefulWidget {
  const GameRecommendScreen({super.key});

  @override
  State<GameRecommendScreen> createState() => _GameRecommendScreenState();
}

class _GameRecommendScreenState extends State<GameRecommendScreen> {
  final RecommendationService _recommendationService = RecommendationService();

  int _currentStep = 0;
  int _playerCount = 3;
  String _gameType = 'strategy';
  int _duration = 60;
  String _beginnerLevel = 'mixed';
  String _stylePreference = 'competitive';

  List<GameDetail> _recommendations = [];
  bool _isRecommending = false;

  final List<_Question> _questions = [
    _Question(
      title: '你们有多少人一起玩？',
      options: ['2人', '3-4人', '5-6人', '7人以上'],
      values: [2, 4, 6, 8],
    ),
    _Question(
      title: '大家喜欢什么类型的游戏？',
      options: ['策略烧脑', '欢乐休闲', '角色扮演', '推理对抗', '亲子同乐'],
      values: ['strategy', 'party', 'rpg', 'detective', 'family'],
    ),
    _Question(
      title: '预计玩多长时间？',
      options: ['30分钟以内', '1小时左右', '2小时以上'],
      values: [30, 60, 120],
    ),
    _Question(
      title: '是否有新手玩家？',
      options: ['全部是老手', '有新手', '混合'],
      values: ['all_experienced', 'has_beginner', 'mixed'],
    ),
    _Question(
      title: '偏好哪种游戏风格？',
      options: ['建造经营', '卡牌构筑', '嘴炮谈判', '合作通关', '竞争对抗'],
      values: ['engine', 'card', 'talk', 'cooperative', 'competitive'],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('桌游推荐'),
      ),
      body: _isRecommending ? _buildLoading() : _buildContent(),
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('正在为您推荐...'),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_recommendations.isEmpty) {
      return _buildQuestionnaire();
    }
    return _buildRecommendations();
  }

  Widget _buildQuestionnaire() {
    return Column(
      children: [
        // Progress indicator
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: List.generate(_questions.length, (index) {
              return Expanded(
                child: Container(
                  height: 4,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: index <= _currentStep
                        ? AppTheme.primaryColor
                        : Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }),
          ),
        ),
        // Question
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '问题 ${_currentStep + 1}/${_questions.length}',
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
                const SizedBox(height: 8),
                Text(
                  _questions[_currentStep].title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),
                ...List.generate(_questions[_currentStep].options.length, (index) {
                  final option = _questions[_currentStep].options[index];
                  final value = _questions[_currentStep].values[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _OptionButton(
                      label: option,
                      isSelected: _isOptionSelected(value),
                      onTap: () => _selectOption(value),
                    ),
                  );
                }),
                const Spacer(),
                Row(
                  children: [
                    if (_currentStep > 0)
                      TextButton(
                        onPressed: () => setState(() => _currentStep--),
                        child: const Text('上一步'),
                      ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: _currentStep < _questions.length - 1
                          ? () => setState(() => _currentStep++)
                          : _getRecommendations,
                      child: Text(
                        _currentStep < _questions.length - 1 ? '下一步' : '开始推荐',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  bool _isOptionSelected(dynamic value) {
    switch (_currentStep) {
      case 0:
        return _playerCount == value;
      case 1:
        return _gameType == value;
      case 2:
        return _duration == value;
      case 3:
        return _beginnerLevel == value;
      case 4:
        return _stylePreference == value;
      default:
        return false;
    }
  }

  void _selectOption(dynamic value) {
    setState(() {
      switch (_currentStep) {
        case 0:
          _playerCount = value as int;
          break;
        case 1:
          _gameType = value as String;
          break;
        case 2:
          _duration = value as int;
          break;
        case 3:
          _beginnerLevel = value as String;
          break;
        case 4:
          _stylePreference = value as String;
          break;
      }
    });
  }

  void _getRecommendations() {
    setState(() => _isRecommending = true);

    // Simulate API call with demo data
    Future.delayed(const Duration(seconds: 1), () {
      final answers = RecommendationAnswer(
        id: '',
        storeId: '',
        playerCount: _playerCount,
        gameType: _gameType,
        duration: _duration,
        beginnerLevel: _beginnerLevel,
        stylePreference: _stylePreference,
      );

      // Demo games - in production, fetch from BGG/集石
      final games = _getDemoGames();

      setState(() {
        _recommendations = _recommendationService.recommendGames(games, answers);
        _isRecommending = false;
      });
    });
  }

  List<GameDetail> _getDemoGames() {
    return [
      GameDetail(
        id: '1',
        name: '卡坦岛',
        minPlayers: 3,
        maxPlayers: 4,
        playTime: 90,
        complexity: 1.8,
        categories: ['strategy', 'family'],
        mechanics: ['engine building', 'negotiation'],
        scoringTypes: [
          ScoringType(type: 'score', label: '积分制', fields: [
            ScoringField(key: 'points', label: '得分', type: 'number'),
          ]),
        ],
      ),
      GameDetail(
        id: '2',
        name: '德国心脏病',
        minPlayers: 2,
        maxPlayers: 6,
        playTime: 30,
        complexity: 1.0,
        categories: ['party', 'family'],
        mechanics: ['reaction', 'hand management'],
        scoringTypes: [
          ScoringType(type: 'winloss', label: '胜负制', fields: [
            ScoringField(key: 'result', label: '结果', type: 'select', options: ['胜利', '失败']),
          ]),
        ],
      ),
      GameDetail(
        id: '3',
        name: '璀璨宝石',
        minPlayers: 2,
        maxPlayers: 4,
        playTime: 45,
        complexity: 2.0,
        categories: ['strategy'],
        mechanics: ['engine building', 'set collection'],
        scoringTypes: [
          ScoringType(type: 'score', label: '积分制', fields: [
            ScoringField(key: 'points', label: '得分', type: 'number'),
          ]),
        ],
      ),
      GameDetail(
        id: '4',
        name: '星际旅行',
        minPlayers: 3,
        maxPlayers: 6,
        playTime: 60,
        complexity: 2.5,
        categories: ['strategy', 'cooperative'],
        mechanics: ['cooperative', 'team'],
        scoringTypes: [
          ScoringType(type: 'score', label: '积分制', fields: [
            ScoringField(key: 'points', label: '得分', type: 'number'),
          ]),
        ],
      ),
      GameDetail(
        id: '5',
        name: '狼人杀',
        minPlayers: 6,
        maxPlayers: 12,
        playTime: 45,
        complexity: 1.5,
        categories: ['party', 'detective'],
        mechanics: ['hidden roles', 'bluffing'],
        scoringTypes: [
          ScoringType(type: 'winloss', label: '胜负制', fields: [
            ScoringField(key: 'result', label: '结果', type: 'select', options: ['胜利', '失败']),
          ]),
        ],
      ),
    ];
  }

  Widget _buildRecommendations() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Text(
                '为您推荐',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              TextButton(
                onPressed: () {
                  setState(() {
                    _recommendations = [];
                    _currentStep = 0;
                  });
                },
                child: const Text('重新测试'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _recommendations.length,
            itemBuilder: (context, index) {
              final game = _recommendations[index];
              return _RecommendationCard(
                game: game,
                rank: index + 1,
                answers: RecommendationAnswer(
                  id: '',
                  storeId: '',
                  playerCount: _playerCount,
                  gameType: _gameType,
                  duration: _duration,
                  beginnerLevel: _beginnerLevel,
                  stylePreference: _stylePreference,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Question {
  final String title;
  final List<String> options;
  final List<dynamic> values;

  _Question({required this.title, required this.options, required this.values});
}

class _OptionButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _OptionButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.textPrimary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  final GameDetail game;
  final int rank;
  final RecommendationAnswer answers;

  const _RecommendationCard({
    required this.game,
    required this.rank,
    required this.answers,
  });

  @override
  Widget build(BuildContext context) {
    final recommendationService = RecommendationService();
    final score = recommendationService.calculateMatchScore(game, answers);
    final percentage = (score * 100).toInt();

    Color rankColor;
    IconData rankIcon;
    switch (rank) {
      case 1:
        rankColor = const Color(0xFFFFD700);
        rankIcon = Icons.emoji_events;
        break;
      case 2:
        rankColor = const Color(0xFFC0C0C0);
        rankIcon = Icons.emoji_events;
        break;
      case 3:
        rankColor = const Color(0xFFCD7F32);
        rankIcon = Icons.emoji_events;
        break;
      default:
        rankColor = Colors.grey;
        rankIcon = Icons.circle;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Rank badge
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: rankColor.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(rankIcon, color: rankColor, size: 24),
            ),
            const SizedBox(width: 12),
            // Game info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    game.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${game.playerRange} · ${game.playTimeFormatted} · 复杂度 ${game.complexityLabel}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  // Tags
                  Wrap(
                    spacing: 6,
                    children: game.categories.take(3).map((cat) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          cat,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            // Match percentage
            Column(
              children: [
                Text(
                  '$percentage%',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: _getMatchColor(percentage),
                  ),
                ),
                const Text(
                  '匹配',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getMatchColor(int percentage) {
    if (percentage >= 80) return AppTheme.successColor;
    if (percentage >= 60) return AppTheme.secondaryColor;
    return AppTheme.errorColor;
  }
}