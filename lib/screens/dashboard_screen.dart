import 'package:flutter/material.dart';

import '../widgets/theme_toggle_button.dart';

import 'package:provider/provider.dart';

import '../models/learning_recommendation.dart';
import '../theme/app_palette.dart';
import '../providers/learning_provider.dart';
import '../widgets/module_radar_chart.dart';
import '../widgets/simulation_banner.dart';
import 'assessment_form_screen.dart';
import 'recommendations_screen.dart';
import '../widgets/global_action_fabs.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  String _duration(int minutes) {
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    if (hours == 0) return '$rest min';
    if (rest == 0) return '$hours h';
    return '$hours h $rest min';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LearningProvider>(
      builder: (context, provider, _) {
        final average = provider.globalWeightedAverage;
        final recommendations = provider.recommendations
            .where((item) => item.priority != RecommendationPriority.faible)
            .take(3)
            .toList();
        final recent = provider.assessments.take(5).toList();

        return CustomScrollView(
          slivers: [
            const SliverAppBar(
              floating: true,
              title: Text('Tableau de bord'),
              actions: [ThemeToggleButton()],
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 160),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'VOTRE ESPACE D’APPRENTISSAGE',
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.1,
                                    ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Un aperçu clair de votre progression.',
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'Vos résultats et votre temps d’étude réunis au même endroit.',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            Icons.auto_awesome_rounded,
                            color: Theme.of(context).colorScheme.primary,
                            size: 26,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 650
                          ? 3
                          : constraints.maxWidth >= 360
                          ? 2
                          : 1;
                      final width =
                          (constraints.maxWidth - (columns - 1) * 12) / columns;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: width,
                            child: _KpiCard(
                              icon: Icons.trending_up,
                              label: 'Moyenne générale',
                              value: average == null
                                  ? 'N/A'
                                  : '${average.toStringAsFixed(1)} /20',
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: _KpiCard(
                              icon: Icons.timer_outlined,
                              label: 'Temps d’étude',
                              value: _duration(provider.totalDurationMinutes),
                            ),
                          ),
                          SizedBox(
                            width: columns == 2 ? constraints.maxWidth : width,
                            child: _KpiCard(
                              icon: Icons.assignment_outlined,
                              label: 'Évaluations',
                              value: '${provider.assessments.length}',
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Profil des modules',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Moyennes sur 20 · priorité aux modules à consolider',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: ModuleRadarChart(
                        onReviewModule: (module) {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => Scaffold(
                                floatingActionButton: GlobalActionFabs(
                                  preselectedModuleId: module.id,
                                ),
                                body: RecommendationsScreen(
                                  moduleId: module.id,
                                ),
                              ),
                            ),
                          );
                        },
                        modules: provider.modules,
                        averages: {
                          for (final module in provider.modules)
                            module.id: provider
                                .metricsForModule(module.id)
                                .average,
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Progression par module',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Moyenne des évaluations sur 20',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          ...provider.modules.map((module) {
                            final metrics = provider.metricsForModule(
                              module.id,
                            );
                            final average = metrics.average ?? 0;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          module.name,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        metrics.average == null
                                            ? 'N/A'
                                            : '${average.toStringAsFixed(1)} /20',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 7),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: LinearProgressIndicator(
                                      value: metrics.average == null
                                          ? 0
                                          : average / 20,
                                      minHeight: 10,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                      backgroundColor: Theme.of(context)
                                          .colorScheme
                                          .surfaceContainerHighest,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Modules prioritaires',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  if (recommendations.isEmpty)
                    const Text('Aucune recommandation prioritaire.')
                  else
                    ...recommendations.map((item) {
                      const priorityColor = AppPalette.review;
                      return Card(
                        color: Theme.of(context).colorScheme.tertiaryContainer,
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: AppPalette.reviewBackground,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.priority_high_rounded,
                                      color: priorityColor,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      item.moduleName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                item.reason,
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onTertiaryContainer,
                                ),
                              ),
                              const SizedBox(height: 8),
                              SimulationBanner(
                                compact: true,
                                message: item.sourceLabel,
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 16),
                  Text(
                    'Séances récentes',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  if (recent.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Aucune séance enregistrée.'),
                      ),
                    )
                  else
                    ...recent.map((assessment) {
                      final module = provider.modules.firstWhere(
                        (item) => item.id == assessment.moduleId,
                      );
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Text(
                              assessment.score.toStringAsFixed(
                                assessment.score.truncateToDouble() ==
                                        assessment.score
                                    ? 0
                                    : 1,
                              ),
                            ),
                          ),
                          title: Text(module.name),
                          subtitle: Text(
                            '${assessment.durationMinutes} min · ${assessment.date.day}/${assessment.date.month}/${assessment.date.year}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => AssessmentFormScreen(
                                  assessment: assessment,
                                ),
                              ),
                            );
                          },
                        ),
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

class _KpiCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _KpiCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: Theme.of(context).colorScheme.primary,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
    );
  }
}
