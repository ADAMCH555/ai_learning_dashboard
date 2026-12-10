import 'package:flutter/material.dart';

import '../widgets/theme_toggle_button.dart';

import 'package:provider/provider.dart';

import '../data/recommendation_engine.dart';
import '../providers/learning_provider.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  int _periodIndex = 2;
  String? _moduleId;

  int? get _lastDays => switch (_periodIndex) {
    0 => 7,
    1 => 30,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    return Consumer<LearningProvider>(
      builder: (context, provider, _) {
        final assessments = provider.filteredAssessments(
          lastDays: _lastDays,
          moduleId: _moduleId,
        );
        final modules = _moduleId == null
            ? provider.modules
            : provider.modules
                  .where((module) => module.id == _moduleId)
                  .toList();

        return CustomScrollView(
          slivers: [
            const SliverAppBar(
              floating: true,
              title: Text('Statistiques'),
              actions: [ThemeToggleButton()],
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 160),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Text(
                    'Période',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 0, label: Text('7 jours')),
                      ButtonSegment(value: 1, label: Text('30 jours')),
                      ButtonSegment(value: 2, label: Text('Tout')),
                    ],
                    selected: {_periodIndex},
                    onSelectionChanged: (values) =>
                        setState(() => _periodIndex = values.first),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _moduleId,
                    decoration: const InputDecoration(
                      labelText: 'Module',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Tous les modules'),
                      ),
                      ...provider.modules.map(
                        (module) => DropdownMenuItem<String?>(
                          value: module.id,
                          child: Text(module.name),
                        ),
                      ),
                    ],
                    onChanged: (value) => setState(() => _moduleId = value),
                  ),
                  const SizedBox(height: 20),
                  if (assessments.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Aucune donnée sur cette période.'),
                      ),
                    )
                  else
                    ...modules.map((module) {
                      final moduleItems = assessments
                          .where((item) => item.moduleId == module.id)
                          .toList();
                      if (moduleItems.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      final metrics = computeMetrics(moduleItems);
                      final duration = moduleItems.fold<int>(
                        0,
                        (sum, item) => sum + item.durationMinutes,
                      );
                      return _ModuleBar(
                        name: module.name,
                        average: metrics.average,
                        durationMinutes: duration,
                        count: moduleItems.length,
                      );
                    }),
                ]),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ModuleBar extends StatelessWidget {
  const _ModuleBar({
    required this.name,
    required this.average,
    required this.durationMinutes,
    required this.count,
  });

  final String name;
  final double? average;
  final int durationMinutes;
  final int count;

  @override
  Widget build(BuildContext context) {
    final averageValue = average ?? 0;
    final hours = durationMinutes / 60;
    final maxHours = hours > 3 ? hours : 3.0;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            const Text('Moyenne'),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: averageValue / 20,
                minHeight: 12,
                backgroundColor: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${averageValue.toStringAsFixed(1)} /20 · $count note${count > 1 ? 's' : ''}',
            ),
            const SizedBox(height: 12),
            const Text('Temps passé'),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (hours / maxHours).clamp(0.0, 1.0),
                minHeight: 12,
                color: Theme.of(context).colorScheme.primary,
                backgroundColor: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text('${hours.toStringAsFixed(1)} h'),
          ],
        ),
      ),
    );
  }
}
