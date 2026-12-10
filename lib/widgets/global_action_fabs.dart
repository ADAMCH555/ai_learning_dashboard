import 'package:flutter/material.dart';

import '../screens/assessment_form_screen.dart';
import '../screens/chatbot_screen.dart';

class GlobalActionFabs extends StatelessWidget {
  const GlobalActionFabs({super.key, this.preselectedModuleId});
  final String? preselectedModuleId;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        FloatingActionButton.small(
          heroTag: 'fab_chatbot',
          tooltip: 'Assistant Révision IA',
          backgroundColor: colors.tertiaryContainer,
          foregroundColor: colors.onTertiaryContainer,
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const ChatbotScreen())),
          child: const Icon(Icons.smart_toy_outlined),
        ),
        const SizedBox(height: 12),
        FloatingActionButton.extended(
          heroTag: 'fab_add_assessment',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  AssessmentFormScreen(initialModuleId: preselectedModuleId),
            ),
          ),
          icon: const Icon(Icons.add),
          label: const Text('Saisir une note'),
        ),
      ],
    );
  }
}
