import 'package:flutter/material.dart';
import '../config/theme.dart';

class GameCard extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final String type;
  final int availableCount;
  final int totalCount;
  final VoidCallback? onTap;
  final VoidCallback? onBorrow;

  const GameCard({
    super.key,
    required this.name,
    this.imageUrl,
    required this.type,
    required this.availableCount,
    required this.totalCount,
    this.onTap,
    this.onBorrow,
  });

  @override
  Widget build(BuildContext context) {
    final isAvailable = availableCount > 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Game image
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: imageUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(imageUrl!, fit: BoxFit.cover),
                      )
                    : const Icon(Icons.casino, color: Colors.grey),
              ),
              const SizedBox(width: 12),
              // Game info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      type,
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                  ],
                ),
              ),
              // Availability
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isAvailable
                          ? AppTheme.successColor.withValues(alpha: 0.1)
                          : AppTheme.errorColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      isAvailable ? '可借' : '已借完',
                      style: TextStyle(
                        color: isAvailable
                            ? AppTheme.successColor
                            : AppTheme.errorColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '剩余 $availableCount/$totalCount',
                    style: TextStyle(color: Colors.grey[600], fontSize: 11),
                  ),
                  if (onBorrow != null) ...[
                    const SizedBox(height: 4),
                    IconButton(
                      tooltip: '借用游戏',
                      visualDensity: VisualDensity.compact,
                      onPressed: onBorrow,
                      icon: const Icon(Icons.output, size: 20),
                      color: AppTheme.primaryColor,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
