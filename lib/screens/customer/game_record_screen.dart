import 'package:flutter/material.dart';
import '../../models/game.dart';
import '../../services/game_record_service.dart';

class GameRecordScreen extends StatefulWidget {
  final Game game;
  final String sessionId;
  final String currentUserId;

  const GameRecordScreen({
    super.key,
    required this.game,
    required this.sessionId,
    required this.currentUserId,
  });

  @override
  State<GameRecordScreen> createState() => _GameRecordScreenState();
}

class _GameRecordScreenState extends State<GameRecordScreen> {
  final GameRecordService _recordService = GameRecordService();
  final List<_PlayerDraft> _players = [];
  late List<ScoringType> _scoringTypes;
  late ScoringType _selectedScoringType;
  late int _durationMinutes;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _scoringTypes = widget.game.scoringTypes.isEmpty
        ? [
            ScoringType(
              type: 'score',
              label: '积分制',
              fields: [ScoringField(key: 'points', label: '得分')],
            ),
          ]
        : widget.game.scoringTypes;
    _selectedScoringType = _scoringTypes.first;
    _durationMinutes = widget.game.playTime;
    _players.addAll([
      _PlayerDraft(userId: widget.currentUserId, name: '我'),
      _PlayerDraft(userId: 'guest-1', name: '玩家 2'),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('记录《${widget.game.name}》')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('计分方式', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: _scoringTypes.map((type) {
              return ChoiceChip(
                label: Text(type.label),
                selected: type.type == _selectedScoringType.type,
                onSelected: (_) {
                  setState(() => _selectedScoringType = type);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          TextFormField(
            initialValue: '$_durationMinutes',
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: '本局时长（分钟）',
              prefixIcon: Icon(Icons.schedule),
            ),
            onChanged: (value) {
              _durationMinutes = int.tryParse(value) ?? widget.game.playTime;
            },
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  '玩家结果',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: '添加玩家',
                onPressed: _players.length < widget.game.maxPlayers
                    ? _addPlayer
                    : null,
                icon: const Icon(Icons.person_add_alt_1),
              ),
            ],
          ),
          ...List.generate(
            _players.length,
            (index) => _buildPlayer(index, _players[index]),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: const Text('保存本局记录'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayer(int index, _PlayerDraft player) {
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: player.nameController,
                    decoration: InputDecoration(labelText: '玩家 ${index + 1}'),
                  ),
                ),
                if (index > 0 && _players.length > 2)
                  IconButton(
                    tooltip: '移除玩家',
                    onPressed: () {
                      setState(() {
                        final removed = _players.removeAt(index);
                        removed.dispose();
                      });
                    },
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
              ],
            ),
            ..._selectedScoringType.fields.map(
              (field) => Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _buildField(player, field),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(_PlayerDraft player, ScoringField field) {
    if (field.type == 'select') {
      final options = field.options ?? const <String>[];
      final current = player.selectedValues[field.key];
      return DropdownButtonFormField<String>(
        initialValue: options.contains(current) ? current : null,
        decoration: InputDecoration(labelText: field.label),
        items: options
            .map((value) => DropdownMenuItem(value: value, child: Text(value)))
            .toList(),
        onChanged: (value) {
          setState(() => player.selectedValues[field.key] = value);
        },
      );
    }
    final controller = player.controllerFor(field.key);
    return TextField(
      controller: controller,
      keyboardType: field.type == 'number'
          ? TextInputType.number
          : TextInputType.text,
      decoration: InputDecoration(labelText: field.label),
    );
  }

  void _addPlayer() {
    setState(() {
      _players.add(
        _PlayerDraft(
          userId: 'guest-${_players.length}',
          name: '玩家 ${_players.length + 1}',
        ),
      );
    });
  }

  Future<void> _save() async {
    for (final player in _players) {
      if (player.nameController.text.trim().isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('请输入所有玩家名称')));
        return;
      }
    }
    setState(() => _saving = true);
    try {
      final rawScores = _players.map((player) {
        final details = <String, dynamic>{};
        for (final field in _selectedScoringType.fields) {
          if (field.type == 'select') {
            details[field.key] = player.selectedValues[field.key] ?? '';
          } else {
            final value = player.controllerFor(field.key).text.trim();
            details[field.key] = field.type == 'number'
                ? int.tryParse(value) ?? 0
                : value;
          }
        }
        final score =
            details['points'] as int? ?? (details['result'] == '胜利' ? 1 : 0);
        return _RecordScore(player: player, score: score, details: details);
      }).toList();
      final sorted = [...rawScores]..sort((a, b) => b.score.compareTo(a.score));
      final scores = rawScores.map((item) {
        return PlayerScore(
          userId: item.player.userId,
          userName: item.player.nameController.text.trim(),
          score: item.score,
          rank: sorted.indexOf(item) + 1,
          details: item.details,
        );
      }).toList();

      await _recordService.createRecord(
        GameRecord(
          id: '',
          ownerId: widget.currentUserId,
          sessionId: widget.sessionId,
          gameId: widget.game.id,
          gameName: widget.game.name,
          date: DateTime.now(),
          duration: _durationMinutes,
          scoringType: _selectedScoringType.type,
          scores: scores,
        ),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error'.replaceFirst('Bad state: ', ''))),
      );
    }
  }

  @override
  void dispose() {
    for (final player in _players) {
      player.dispose();
    }
    super.dispose();
  }
}

class _PlayerDraft {
  final String userId;
  final TextEditingController nameController;
  final Map<String, TextEditingController> fieldControllers = {};
  final Map<String, String?> selectedValues = {};

  _PlayerDraft({required this.userId, required String name})
    : nameController = TextEditingController(text: name);

  TextEditingController controllerFor(String key) {
    return fieldControllers.putIfAbsent(key, TextEditingController.new);
  }

  void dispose() {
    nameController.dispose();
    for (final controller in fieldControllers.values) {
      controller.dispose();
    }
  }
}

class _RecordScore {
  final _PlayerDraft player;
  final int score;
  final Map<String, dynamic> details;

  const _RecordScore({
    required this.player,
    required this.score,
    required this.details,
  });
}
