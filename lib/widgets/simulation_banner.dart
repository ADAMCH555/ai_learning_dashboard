import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

class SimulationBanner extends StatelessWidget {
  const SimulationBanner({super.key, this.compact = false, this.message});

  final bool compact;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: compact ? null : double.infinity,
      padding: EdgeInsets.all(compact ? 8 : 12),
      decoration: BoxDecoration(
        color: AppPalette.reviewBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.2),
        ),
      ),
      child: Text(
        message ??
            (compact
                ? 'Simulation locale'
                : 'Simulation locale — Indicateurs pédagogiques basés sur des règles explicables. Ceci ne constitue pas une évaluation de vos capacités.'),
        style: TextStyle(
          color: AppPalette.review,
          fontWeight: FontWeight.w700,
          fontSize: compact ? 11 : 13,
        ),
      ),
    );
  }
}
