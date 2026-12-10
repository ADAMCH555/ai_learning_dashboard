import 'package:flutter/material.dart';

import '../widgets/theme_toggle_button.dart';

import 'package:provider/provider.dart';

import '../models/learning_module.dart';
import '../providers/learning_provider.dart';
import '../widgets/simulation_banner.dart';
import '../widgets/trend_badge.dart';
import '../widgets/global_action_fabs.dart';
import 'assessment_form_screen.dart';

class ModuleDetailScreen extends StatelessWidget {
  const ModuleDetailScreen({super.key, required this.module});

  final LearningModule module;

  @override
  Widget build(BuildContext context) {
    return Consumer<LearningProvider>(
      builder: (context, provider, _) {
        final metrics = provider.metricsForModule(module.id);
        final assessments = provider.assessmentsForModule(module.id);
        final recommendation = provider.recommendations.firstWhere(
          (item) => item.moduleId == module.id,
        );
        final duration = provider.durationForModule(module.id);
        final hours = duration ~/ 60;
        final minutes = duration % 60;

        return Scaffold(
          floatingActionButton: GlobalActionFabs(
            preselectedModuleId: module.id,
          ),
          appBar: AppBar(
            title: Text(module.name),
            actions: const [ThemeToggleButton()],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 160),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Coefficient ${module.coefficient.toStringAsFixed(1)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        metrics.average == null
                            ? 'Moyenne : N/A'
                            : '${metrics.average!.toStringAsFixed(1)} /20',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 8),
                      TrendBadge(metrics: metrics),
                      const SizedBox(height: 8),
                      Text(
                        'Temps total : ${hours > 0 ? '$hours h ' : ''}$minutes min',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SimulationBanner(),
                      const SizedBox(height: 10),
                      Text(
                        'Conseil pédagogique',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(recommendation.reason),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Évaluations',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              if (assessments.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Aucune évaluation enregistrée.'),
                  ),
                ),
              ...assessments.map(
                (assessment) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text('${assessment.score.toStringAsFixed(1)} /20'),
                    subtitle: Text(
                      '${assessment.durationMinutes} min · ${assessment.date.day}/${assessment.date.month}/${assessment.date.year}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Modifier',
                          icon: const Icon(Icons.edit),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => AssessmentFormScreen(
                                  assessment: assessment,
                                ),
                              ),
                            );
                          },
                        ),
                        IconButton(
                          tooltip: 'Supprimer',
                          icon: Icon(
                            Icons.delete_outline,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          onPressed: () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (dialogContext) => AlertDialog(
                                title: const Text('Supprimer la note ?'),
                                content: const Text(
                                  'Cette évaluation sera retirée des calculs.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext, false),
                                    child: const Text('Annuler'),
                                  ),
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Theme.of(context)
                                          .colorScheme
                                          .error,
                                      foregroundColor: Theme.of(context)
                                          .colorScheme
                                          .onError,
                                    ),
                                    onPressed: () =>
                                        Navigator.pop(dialogContext, true),
                                    child: const Text('Supprimer'),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed == true) {
                              provider.deleteAssessment(assessment.id);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
