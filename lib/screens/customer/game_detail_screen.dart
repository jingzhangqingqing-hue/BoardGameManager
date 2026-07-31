import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../models/game.dart';
import '../../providers/game_provider.dart';
import '../../services/bgg_service.dart';

class GameDetailScreen extends StatefulWidget {
  final Game game;
  final String? sessionId;
  final String? userId;

  const GameDetailScreen({
    super.key,
    required this.game,
    this.sessionId,
    this.userId,
  });

  @override
  State<GameDetailScreen> createState() => _GameDetailScreenState();
}

class _GameDetailScreenState extends State<GameDetailScreen> {
  GameDetail? _remoteDetail;
  bool _loadingRemote = false;

  GameDetail get _detail => _remoteDetail ?? widget.game.toDetail();

  @override
  void initState() {
    super.initState();
    if (widget.game.bggId != null) {
      _loadBggDetail();
    }
  }

  Future<void> _loadBggDetail() async {
    setState(() => _loadingRemote = true);
    final detail = await BggService().getGameDetails(widget.game.bggId!);
    if (!mounted) return;
    setState(() {
      _remoteDetail = detail;
      _loadingRemote = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    final canBorrow =
        widget.sessionId != null &&
        widget.userId != null &&
        widget.game.availableCount > 0;
    return Scaffold(
      appBar: AppBar(title: Text(widget.game.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: detail.imageUrl == null
                  ? Container(
                      color: Colors.grey[200],
                      child: const Icon(Icons.casino_outlined, size: 64),
                    )
                  : Image.network(
                      detail.imageUrl!,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Container(
                        color: Colors.grey[200],
                        child: const Icon(
                          Icons.broken_image_outlined,
                          size: 48,
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            detail.name,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoChip(icon: Icons.group_outlined, label: detail.playerRange),
              _InfoChip(icon: Icons.schedule, label: detail.playTimeFormatted),
              _InfoChip(
                icon: Icons.psychology_outlined,
                label: '复杂度 ${detail.complexityLabel}',
              ),
              if (detail.rating != null)
                _InfoChip(
                  icon: Icons.star_outline,
                  label: 'BGG ${detail.rating!.toStringAsFixed(1)}',
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text('游戏介绍', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            detail.description?.trim().isNotEmpty == true
                ? detail.description!
                : '暂无详细介绍',
            style: const TextStyle(height: 1.6),
          ),
          if (detail.categories.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('类型', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(detail.categories.join(' · ')),
          ],
          if (detail.mechanics.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('机制', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(detail.mechanics.join(' · ')),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              const Icon(Icons.inventory_2_outlined, size: 18),
              const SizedBox(width: 8),
              Text(
                '门店库存 ${widget.game.availableCount}/${widget.game.totalCount}',
              ),
              if (_loadingRemote) ...[
                const Spacer(),
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ],
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: canBorrow ? _borrow : null,
              icon: const Icon(Icons.output),
              label: Text(
                widget.sessionId == null
                    ? '签到后可借用'
                    : widget.game.availableCount > 0
                    ? '借用这款游戏'
                    : '暂无库存',
              ),
            ),
          ),
          if (widget.game.bggId != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _remoteDetail == null && !_loadingRemote
                    ? '当前展示门店资料，BGG 数据暂时不可用'
                    : '游戏资料来源：BGG 与门店库存',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _borrow() async {
    final provider = context.read<GameProvider>();
    final ok = await provider.borrowGame(
      gameId: widget.game.id,
      userId: widget.userId!,
      sessionId: widget.sessionId!,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? '已借出《${widget.game.name}》' : provider.error ?? '借用失败',
        ),
      ),
    );
    if (ok) Navigator.pop(context);
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppTheme.primaryColor),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}
