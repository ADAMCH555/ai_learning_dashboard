import 'package:ai_learning_dashboard/main.dart';
import 'package:ai_learning_dashboard/providers/learning_provider.dart';
import 'package:ai_learning_dashboard/screens/chatbot_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('theme toggle applies across routes and switches back', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => LearningProvider(),
        child: const MyApp(),
      ),
    );
    await tester.tap(find.byTooltip('Activer le mode sombre'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    await tester.tap(find.byTooltip('Assistant Révision IA'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(ChatbotScreen))).brightness,
      Brightness.dark,
    );
    await tester.tap(find.byTooltip('Activer le mode clair'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
    expect(tester.takeException(), isNull);
  });
}
