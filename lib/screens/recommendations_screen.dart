import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/learning_recommendation.dart';
import '../theme/app_palette.dart';
import '../providers/learning_provider.dart';
import '../widgets/simulation_banner.dart';

class RecommendationsScreen extends StatelessWidget {
  const RecommendationsScreen({super.key, this.moduleId});

  final String? moduleId;

  @override
  Widget build(BuildContext context) {
    return Consumer<LearningProvider>(
      builder: (context, provider, _) {
        return CustomScrollView(
          slivers: [
            const SliverAppBar(floating: true, title: Text('Recommandations')),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const SimulationBanner(),
                  const SizedBox(height: 12),
                  ...provider.recommendations
                      .where(
                        (item) => moduleId == null || item.moduleId == moduleId,
                      )
                      .map((item) {
                        final Color color;
                        final Color background;
                        final String priorityLabel;
                        switch (item.priority) {
                          case RecommendationPriority.forte:
                            color = AppPalette.review;
                            background = AppPalette.reviewBackground;
                            priorityLabel = 'Forte';
                            break;
                          case RecommendationPriority.moyenne:
                            color = AppPalette.inProgressText;
                            background = AppPalette.inProgressBackground;
                            priorityLabel = 'Moyenne';
                            break;
                          case RecommendationPriority.faible:
                            color = AppPalette.masteredText;
                            background = AppPalette.masteredBackground;
                            priorityLabel = 'Faible';
                            break;
                        }
                        return Card(
                          color: Theme.of(context)
                              .colorScheme
                              .tertiaryContainer,
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.moduleName,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: background,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        priorityLabel,
                                        style: TextStyle(
                                          color: color,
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
                                const SizedBox(height: 10),
                                const SimulationBanner(compact: true),
                              ],
                            ),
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
