import 'package:flutter/material.dart';

import 'assessment_form_screen.dart';
import 'dashboard_screen.dart';
import 'modules_screen.dart';
import 'recommendations_screen.dart';
import 'statistics_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _index = 0;

  final _screens = const [
    DashboardScreen(),
    ModulesScreen(),
    RecommendationsScreen(),
    StatisticsScreen(),
  ];

  void _addResult() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const AssessmentFormScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    final colors = Theme.of(context).colorScheme;
    final content = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: IndexedStack(index: _index, children: _screens),
      ),
    );
    return Scaffold(
      body: wide
          ? Row(
              children: [
                Container(
                  width: 248,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border(
                      right: BorderSide(color: colors.outlineVariant),
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 32, 20, 32),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: colors.primaryContainer,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  Icons.auto_stories_rounded,
                                  color: colors.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Mon apprentissage',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Un pas à la fois',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: NavigationRail(
                            extended: true,
                            minExtendedWidth: 247,
                            backgroundColor: colors.surface,
                            selectedIndex: _index,
                            onDestinationSelected: (value) =>
                                setState(() => _index = value),
                            destinations: const [
                              NavigationRailDestination(
                                icon: Icon(Icons.dashboard_outlined),
                                selectedIcon: Icon(Icons.dashboard),
                                label: Text('Tableau de bord'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.school_outlined),
                                selectedIcon: Icon(Icons.school),
                                label: Text('Mes modules'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.lightbulb_outline),
                                selectedIcon: Icon(Icons.lightbulb),
                                label: Text('Recommandations'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.bar_chart_outlined),
                                selectedIcon: Icon(Icons.bar_chart),
                                label: Text('Statistiques'),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: FilledButton.icon(
                            onPressed: _addResult,
                            icon: const Icon(Icons.add),
                            label: const Text('Saisir un résultat'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(child: content),
              ],
            )
          : content,
      floatingActionButton: wide
          ? null
          : FloatingActionButton.extended(
              onPressed: _addResult,
              icon: const Icon(Icons.add),
              label: const Text('Saisir un résultat'),
            ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (value) => setState(() => _index = value),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Icon(Icons.school_outlined),
                  selectedIcon: Icon(Icons.school),
                  label: 'Modules',
                ),
                NavigationDestination(
                  icon: Icon(Icons.lightbulb_outline),
                  selectedIcon: Icon(Icons.lightbulb),
                  label: 'Recommandations',
                ),
                NavigationDestination(
                  icon: Icon(Icons.bar_chart_outlined),
                  selectedIcon: Icon(Icons.bar_chart),
                  label: 'Statistiques',
                ),
              ],
            ),
    );
  }
}
