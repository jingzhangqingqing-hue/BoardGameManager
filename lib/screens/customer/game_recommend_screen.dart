import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/game.dart';
import '../../providers/auth_provider.dart';
import '../../providers/game_provider.dart';
import '../../providers/store_provider.dart';
import '../../services/recommendation_service.dart';
import 'game_detail_screen.dart';

class GameRecommendScreen extends StatefulWidget {
  const GameRecommendScreen({super.key});

  @override
  State<GameRecommendScreen> createState() => _GameRecommendScreenState();
}

class _GameRecommendScreenState extends State<GameRecommendScreen> {
  final RecommendationService _recommendationService = RecommendationService();

  int _currentStep = 0;
  int _playerCount = 4;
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
      appBar: AppBar(title: const Text('桌游推荐')),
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
                ...List.generate(_questions[_currentStep].options.length, (
                  index,
                ) {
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

  Future<void> _getRecommendations() async {
    setState(() => _isRecommending = true);
    final storeProvider = context.read<StoreProvider>();
    final gameProvider = context.read<GameProvider>();
    final userId = context.read<AuthProvider>().user?.id;

    try {
      if (storeProvider.stores.isEmpty) {
        await storeProvider.loadStores();
      }
      if (storeProvider.currentStore == null &&
          storeProvider.stores.isNotEmpty) {
        await storeProvider.selectStore(storeProvider.stores.first.id);
      }
      final store = storeProvider.currentStore;
      if (store == null) {
        throw StateError(storeProvider.error ?? '请先选择门店');
      }

      await gameProvider.loadGames(store.id);
      if (gameProvider.error != null) {
        throw StateError(gameProvider.error ?? '游戏加载失败');
      }
      final answers = RecommendationAnswer(
        id: '',
        userId: userId,
        storeId: store.id,
        playerCount: _playerCount,
        gameType: _gameType,
        duration: _duration,
        beginnerLevel: _beginnerLevel,
        stylePreference: _stylePreference,
      );
      final candidates = gameProvider.games
          .where((game) => game.availableCount > 0)
          .map((game) => game.toDetail())
          .toList();
      final recommendations = _recommendationService.recommendGames(
        candidates,
        answers,
        topN: 5,
      );

      try {
        await _recommendationService.saveAnswer(
          RecommendationAnswer(
            id: '',
            userId: userId,
            storeId: answers.storeId,
            playerCount: answers.playerCount,
            gameType: answers.gameType,
            duration: answers.duration,
            beginnerLevel: answers.beginnerLevel,
            stylePreference: answers.stylePreference,
            recommendedGameIds: recommendations.map((game) => game.id).toList(),
          ),
        );
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('推荐已生成，但推荐记录保存失败')));
        }
      }

      if (!mounted) return;
      setState(() => _recommendations = recommendations);
      if (recommendations.isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('当前门店暂无可推荐库存')));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('推荐加载失败，请稍后重试')));
    } finally {
      if (mounted) {
        setState(() => _isRecommending = false);
      }
    }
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
                onTap: () => _openGameDetail(game.id),
                answers: RecommendationAnswer(
                  id: '',
                  storeId: context.read<StoreProvider>().currentStore?.id ?? '',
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

  void _openGameDetail(String gameId) {
    final games = context.read<GameProvider>().games;
    for (final game in games) {
      if (game.id == gameId) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => GameDetailScreen(game: game)),
        );
        return;
      }
    }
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
  final VoidCallback onTap;

  const _RecommendationCard({
    required this.game,
    required this.rank,
    required this.answers,
    required this.onTap,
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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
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
      ),
    );
  }

  Color _getMatchColor(int percentage) {
    if (percentage >= 80) return AppTheme.successColor;
    if (percentage >= 60) return AppTheme.secondaryColor;
    return AppTheme.errorColor;
  }
}
