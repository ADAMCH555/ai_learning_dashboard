import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/learning_module.dart';

class ModuleRadarChart extends StatelessWidget {

  final List<LearningModule> modules;
  final Map<String, double?> averages;
  final ValueChanged<LearningModule>? onReviewModule;

  const ModuleRadarChart({
    super.key,
    required this.modules,
    required this.averages,
    this.onReviewModule,
  });

  bool _hasScore(LearningModule module) {
    final value = averages[module.id];
    return value != null && value.isFinite && value >= 0 && value <= 20;
  }

  @override
  Widget build(BuildContext context) {
    if (modules.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text('Ajoutez un module pour afficher le graphe.'),
      );
    }
    final rated = modules.where(_hasScore).toList()
      ..sort((a, b) => averages[a.id]!.compareTo(averages[b.id]!));
    final unrated = modules.where((module) => !_hasScore(module)).toList();
    final colors = Theme.of(context).colorScheme;
    final mean = rated.isEmpty
        ? 0.0
        : rated.fold<double>(0, (sum, module) => sum + averages[module.id]!) /
              rated.length;

    String tooltip(LearningModule module) {
      final score = averages[module.id]!;
      final difference = score - mean;
      return '${module.name} : ${score.toStringAsFixed(1)} / 20\n'
          'Écart à la moyenne des modules notés : '
          '${difference >= 0 ? '+' : ''}${difference.toStringAsFixed(1)} pts\n'
          'Moyenne : ${mean.toStringAsFixed(1)} / 20';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (rated.length >= 3) ...[
          LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, 320);
              final geometry = _RadarGeometry(size, rated.length);
              return SizedBox(
                height: size.height,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        key: const ValueKey('module-radar'),
                        painter: _RadarPainter(
                          scores: [
                            for (final module in rated) averages[module.id]!,
                          ],
                          gridColor: colors.outlineVariant,
                          primary: colors.primary,
                        ),
                      ),
                    ),
                    for (var i = 0; i < rated.length; i++) ...[
                      Positioned(
                        left: (geometry.point(i, 1.3).dx - 55).clamp(
                          0.0,
                          math.max(0.0, size.width - 110),
                        ),
                        top: geometry.point(i, 1.3).dy - 20,
                        width: 110,
                        child: Text(
                          rated[i].name,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.onSurface,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Positioned(
                        left:
                            geometry.point(i, averages[rated[i].id]! / 20).dx -
                            12,
                        top:
                            geometry.point(i, averages[rated[i].id]! / 20).dy -
                            12,
                        child: Tooltip(
                          message: tooltip(rated[i]),
                          triggerMode: TooltipTriggerMode.tap,
                          child: Semantics(
                            label: tooltip(rated[i]),
                            child: const SizedBox(width: 24, height: 24),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
          Text(
            'Anneau pointillé : seuil de validation à 12 / 20',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
        ] else if (rated.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('Aucun module évalué pour le moment.'),
          ),
        for (final module in [...rated, ...unrated])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        module.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (_hasScore(module)) ...[
                      const SizedBox(width: 12),
                      Text(
                        '${averages[module.id]!.toStringAsFixed(1)} /20',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ],
                ),
                if (rated.length < 3 && _hasScore(module)) ...[
                  const SizedBox(height: 8),
                  Tooltip(
                    message: tooltip(module),
                    triggerMode: TooltipTriggerMode.tap,
                    child: LinearProgressIndicator(
                      key: ValueKey('module-bar-${module.id}'),
                      value: averages[module.id]! / 20,
                      minHeight: 10,
                      borderRadius: BorderRadius.circular(8),
                      color: colors.primary,
                      backgroundColor: colors.outlineVariant,
                      semanticsLabel: tooltip(module),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _ScoreBadge(
                    score: _hasScore(module) ? averages[module.id] : null,
                  ),
                ),
                if (rated.isNotEmpty &&
                    module.id == rated.first.id &&
                    onReviewModule != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => onReviewModule!(module),
                      child: const Text('Voir les thèmes à retravailler →'),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ScoreBadge extends StatelessWidget {
  const _ScoreBadge({required this.score});
  final double? score;

  @override
  Widget build(BuildContext context) {
    final (label, background, foreground, border) = switch (score) {
      null => (
        'Non évalué',
        const Color(0xFFF1F5F9),
        const Color(0xFF64748B),
        const Color(0xFFF1F5F9),
      ),
      < 12 => (
        'À retravailler en priorité',
        const Color(0xFFFFFBEB),
        const Color(0xFFB45309),
        const Color(0xFFFDE68A),
      ),
      < 14 => (
        'À consolider',
        const Color(0xFFF0F9FF),
        const Color(0xFF0369A1),
        const Color(0xFFBAE6FD),
      ),
      _ => (
        'Acquis',
        const Color(0xFFECFDF5),
        const Color(0xFF047857),
        const Color(0xFFA7F3D0),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _RadarGeometry {
  const _RadarGeometry(this.size, this.count);
  final Size size;
  final int count;

  Offset point(int index, double fraction) {
    final radius = math.min(size.width * 0.30, size.height * 0.32);
    final angle = -math.pi / 2 + 2 * math.pi * index / count;
    return Offset(
      size.width / 2 + radius * fraction * math.cos(angle),
      size.height / 2 + radius * fraction * math.sin(angle),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final List<double> scores;
  final Color gridColor;
  final Color primary;
  
  const _RadarPainter({
    required this.scores,
    required this.gridColor,
    required this.primary,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final geometry = _RadarGeometry(size, scores.length);
    Path polygon(double Function(int) fraction) {
      final path = Path();
      for (var i = 0; i < scores.length; i++) {
        final point = geometry.point(i, fraction(i));
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      return path..close();
    }

    final grid = Paint()
      ..color = gridColor
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < scores.length; i++) {
      canvas.drawLine(geometry.point(i, 0), geometry.point(i, 1), grid);
    }
    for (final fraction in [0.25, 0.5, 0.6, 0.75, 1.0]) {
      final ring = polygon((_) => fraction);
      if (fraction == 0.6) {
        final threshold = Paint()
          ..color = const Color(0xFF94A3B8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8;
        for (final metric in ring.computeMetrics()) {
          for (double distance = 0; distance < metric.length; distance += 9) {
            canvas.drawPath(
              metric.extractPath(
                distance,
                math.min(distance + 5, metric.length),
              ),
              threshold,
            );
          }
        }
      } else {
        canvas.drawPath(ring, grid);
      }
    }
    final data = polygon((i) => scores[i] / 20);
    canvas.drawPath(data, Paint()..color = primary.withValues(alpha: 0.12));
    canvas.drawPath(
      data,
      Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    for (var i = 0; i < scores.length; i++) {
      canvas.drawCircle(
        geometry.point(i, scores[i] / 20),
        5,
        Paint()..color = primary,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) =>
      oldDelegate.scores != scores ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.primary != primary;
}
