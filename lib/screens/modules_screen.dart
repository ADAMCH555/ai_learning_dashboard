import 'package:flutter/material.dart';

import '../widgets/theme_toggle_button.dart';

import 'package:provider/provider.dart';

import '../providers/learning_provider.dart';
import '../widgets/module_card.dart';
import 'module_detail_screen.dart';

class ModulesScreen extends StatefulWidget {
  const ModulesScreen({super.key});

  @override
  State<ModulesScreen> createState() => _ModulesScreenState();
}

class _ModulesScreenState extends State<ModulesScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Consumer<LearningProvider>(
      builder: (context, provider, _) {
        final modules = provider.modules
            .where(
              (module) =>
                  module.name.toLowerCase().contains(_query.toLowerCase()),
            )
            .toList();
        return CustomScrollView(
          slivers: [
            const SliverAppBar(
              floating: true,
              title: Text('Mes modules'),
              actions: [ThemeToggleButton()],
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 160),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Rechercher un module',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) => setState(() => _query = value),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(
                        'Tous les modules',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer
                              .withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${modules.length}',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (modules.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 36,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                            const SizedBox(height: 8),
                            const Text('Aucun module trouvé'),
                            const SizedBox(height: 4),
                            Text(
                              'Essayez un autre terme de recherche.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...modules.map((module) {
                      final count = provider.assessments
                          .where((item) => item.moduleId == module.id)
                          .length;
                      return ModuleCard(
                        module: module,
                        metrics: provider.metricsForModule(module.id),
                        noteCount: count,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ModuleDetailScreen(module: module),
                            ),
                          );
                        },
                        onDelete: () => _confirmDeleteModule(
                          context,
                          provider,
                          module.id,
                          module.name,
                          count,
                        ),
                      );
                    }),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _showAddModule(context, provider),
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter un module'),
                  ),
                ]),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDeleteModule(
    BuildContext context,
    LearningProvider provider,
    String moduleId,
    String moduleName,
    int assessmentCount,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer ce module ?'),
        content: Text(
          assessmentCount == 0
              ? 'Le module « $moduleName » sera supprimé.'
              : 'Le module « $moduleName » et ses $assessmentCount '
                    'évaluation${assessmentCount > 1 ? 's' : ''} seront '
                    'supprimés définitivement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      provider.deleteModule(moduleId);
    }
  }

  Future<void> _showAddModule(
    BuildContext context,
    LearningProvider provider,
  ) async {
    final nameController = TextEditingController();
    final coefficientController = TextEditingController(text: '1');
    final formKey = GlobalKey<FormState>();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nouveau module'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Nom'),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Nom requis' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: coefficientController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Coefficient'),
                validator: (value) {
                  final coefficient = double.tryParse(value ?? '');
                  if (coefficient == null ||
                      !coefficient.isFinite ||
                      coefficient <= 0) {
                    return 'Coefficient strictement positif';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              provider.addModule(
                nameController.text,
                double.parse(coefficientController.text),
              );
              Navigator.pop(dialogContext);
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }
}
