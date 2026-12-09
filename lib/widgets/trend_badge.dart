import 'package:flutter/material.dart';

import '../data/recommendation_engine.dart';
import '../theme/app_palette.dart';

class TrendBadge extends StatelessWidget {
  const TrendBadge({super.key, required this.metrics});

  final ModuleMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final Color background;
    final IconData icon;
    switch (metrics.trend) {
      case TrendStatus.up:
        color = AppPalette.masteredText;
        background = AppPalette.masteredBackground;
        icon = Icons.trending_up;
        break;
      case TrendStatus.down:
        color = AppPalette.review;
        background = AppPalette.reviewBackground;
        icon = Icons.trending_down;
        break;
      case TrendStatus.stable:
        color = AppPalette.inProgressText;
        background = AppPalette.inProgressBackground;
        icon = Icons.trending_flat;
        break;
      case TrendStatus.unavailable:
        color = Theme.of(context).colorScheme.onSurfaceVariant;
        background = Theme.of(context).colorScheme.surfaceContainerLow;
        icon = Icons.horizontal_rule;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              metrics.trendLabel,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
