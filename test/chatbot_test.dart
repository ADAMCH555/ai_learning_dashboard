import 'dart:async';
import 'dart:convert';

import 'package:ai_learning_dashboard/main.dart';
import 'package:ai_learning_dashboard/screens/assessment_form_screen.dart';
import 'package:ai_learning_dashboard/screens/chatbot_screen.dart';
import 'package:ai_learning_dashboard/screens/module_detail_screen.dart';
import 'package:ai_learning_dashboard/services/chatbot_service.dart';
import 'package:ai_learning_dashboard/widgets/global_action_fabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'fixtures/learning_fixture.dart';

void main() {
  for (final width in [320.0, 1200.0]) {
    testWidgets('formatted conversation fits width $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 1400);
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      final provider = createLearningProvider();
      final service = ChatbotService(
        client: MockClient(
          (_) async => http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'reply':
                    '## Révisions\n\n1. **Comprendre** le cours.\n'
                    '2. Pratiquer les exercices.\n\n- Relire les erreurs.\n'
                    '- Préparer le prochain quiz.',
                'source': 'Simulation locale',
              }),
            ),
            200,
          ),
        ),
      );
      addTearDown(provider.dispose);
      addTearDown(service.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: MaterialApp(
            theme: ThemeData(useMaterial3: true),
            home: ChatbotScreen(service: service),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'Mon plan');
      await tester.tap(find.byTooltip('Envoyer'));
      await tester.pumpAndSettle();
      final user = find.byKey(const ValueKey('chat-bubble-1-true'));
      final assistant = find.byKey(const ValueKey('chat-bubble-2-false'));
      expect(user, findsOneWidget);
      expect(assistant, findsOneWidget);
      expect(
        tester.getTopLeft(user).dx,
        greaterThan(tester.getTopLeft(assistant).dx),
      );
      final userBox =
          tester.widget<Container>(user).decoration as BoxDecoration;
      final assistantBox =
          tester.widget<Container>(assistant).decoration as BoxDecoration;
      expect(userBox.color, isNot(assistantBox.color));
      expect(find.text('Simulation locale'), findsOneWidget);
      final response = tester.widget<SelectableText>(
        find.descendant(of: assistant, matching: find.byType(SelectableText)),
      );
      final plain = response.textSpan!.toPlainText();
      expect(plain, contains('1. Comprendre'));
      expect(plain, contains('2. Pratiquer'));
      expect(plain, contains('•  Relire'));
      expect(plain, isNot(contains('**')));
      expect(plain, isNot(contains('##')));
      expect(tester.getBottomRight(assistant).dx, lessThanOrEqualTo(width));
      expect(find.byType(TextField), findsOneWidget);
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = Size(width, 640);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(find.byTooltip('Envoyer'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('mobile chat shows offline answer with keyboard visible', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);
    final provider = createLearningProvider();
    final service = ChatbotService(
      client: MockClient((_) async {
        throw http.ClientException('offline');
      }),
    );
    addTearDown(provider.dispose);
    addTearDown(service.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(home: ChatbotScreen(service: service)),
      ),
    );
    await tester.enterText(
      find.byType(TextField),
      'Fais-moi un plan sur 3 jours',
    );
    await tester.tap(find.byTooltip('Envoyer'));
    await tester.pumpAndSettle();
    expect(find.text('Simulation locale'), findsOneWidget);
    expect(find.textContaining('Jour 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('chat context reflects assessment edits and missing scores', () {
    final provider = createLearningProvider();
    addTearDown(provider.dispose);
    final before = ChatbotService.buildStudentContext(provider);
    expect(before['weak_modules'], contains('Dart'));
    final modules = (before['modules'] as List).cast<Map<String, dynamic>>();
    expect(
      modules.firstWhere(
        (module) => module['module'] == 'Bases de Données',
      )['average'],
      isNull,
    );
    final last = provider.assessmentsForModule('dart').first;
    provider.updateAssessment(last.copyWith(score: 18));
    final after = ChatbotService.buildStudentContext(provider);
    expect(after['weak_modules'], isNot(contains('Dart')));
    final reply = ChatbotService.localReply(
      'Analyse ma progression en Dart',
      after,
    );
    expect(reply, contains('14.3/20'));
    expect(reply, contains('+7.0'));
    expect(reply, isNot(contains('11.0/20')));
  });

  test('chat sends current context and only six previous messages', () async {
    final provider = createLearningProvider();
    addTearDown(provider.dispose);
    final service = ChatbotService(
      client: MockClient((request) async {
        expect(request.url.path, '/chat');
        final data = jsonDecode(request.body);
        expect(data['message'], 'Question actuelle');
        expect(data['history'].length, 6);
        expect(data['history'].last['content'], 'message 7');
        expect(data['student_context']['weak_modules'], contains('Dart'));
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'reply': 'Réponse contextualisée',
              'source': 'Assistant IA (Gemini)',
            }),
          ),
          200,
        );
      }),
    );
    addTearDown(service.dispose);
    final response = await service.sendMessage(
      userMessage: 'Question actuelle',
      history: List.generate(
        8,
        (i) => ChatMessageModel(text: 'message $i', isUser: i.isEven),
      ),
      provider: provider,
    );
    expect(response.badge, 'Assistant IA (Gemini)');
    expect(response.text, 'Réponse contextualisée');
  });

  test(
    'offline timeout and invalid responses produce contextual local replies',
    () async {
      final provider = createLearningProvider();
      addTearDown(provider.dispose);
      for (final failure in ['offline', 'timeout', 'invalid', 'http']) {
        final service = ChatbotService(
          timeout: const Duration(milliseconds: 10),
          client: MockClient((_) async {
            if (failure == 'offline') throw http.ClientException('offline');
            if (failure == 'timeout') return Completer<http.Response>().future;
            return http.Response(
              '{"reply": ""}',
              failure == 'http' ? 503 : 200,
            );
          }),
        );
        final reply = await service.sendMessage(
          userMessage: 'Quel module réviser en priorité ?',
          history: [],
          provider: provider,
        );
        expect(reply.text, contains('Dart : moyenne 11.0/20'));
        expect(reply.badge, 'Simulation locale');
        service.dispose();
      }
      for (final module in provider.modules) {
        provider.deleteModule(module.id);
      }
      final empty = ChatbotService.localReply(
        'Priorité ?',
        ChatbotService.buildStudentContext(provider),
      );
      expect(empty, contains('Ajoute un module'));
      expect(empty, isNot(contains('stable')));
    },
  );

  testWidgets(
    'chat prevents duplicate sends and ignores late replies after closing',
    (tester) async {
      final pending = Completer<http.Response>();
      var calls = 0;
      final service = ChatbotService(
        client: MockClient((request) async {
          calls++;
          expect(jsonDecode(request.body)['history'], isEmpty);
          return pending.future;
        }),
      );
      addTearDown(service.dispose);
      final provider = createLearningProvider();
      addTearDown(provider.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: MaterialApp(home: ChatbotScreen(service: service)),
        ),
      );
      await tester.enterText(find.byType(TextField), 'Priorité ?');
      await tester.tap(find.byTooltip('Envoyer'));
      await tester.pump();
      await tester.tap(find.byTooltip('Envoyer'));
      await tester.pump();
      expect(calls, 1);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      pending.complete(
        http.Response('{"reply":"Dart","source":"Simulation locale"}', 200),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'global FABs appear on all tabs and detail preselects its module',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final provider = createLearningProvider();
      addTearDown(provider.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(value: provider, child: const MyApp()),
      );
      for (final label in [
        'Modules',
        'Conseils',
        'Statistiques',
        'Tableau de bord',
      ]) {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        expect(find.byType(GlobalActionFabs), findsOneWidget);
        expect(
          tester.getTopLeft(find.byTooltip('Assistant Révision IA')).dy,
          lessThan(tester.getTopLeft(find.text('Saisir une note')).dy),
        );
      }
      await tester.tap(find.byTooltip('Assistant Révision IA'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatbotScreen), findsOneWidget);
      expect(find.byType(GlobalActionFabs), findsNothing);
      await tester.tap(find.byTooltip('Retour'));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(GlobalActionFabs));
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ModuleDetailScreen(
            module: provider.modules.firstWhere(
              (module) => module.id == 'dart',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Saisir une note'));
      await tester.pumpAndSettle();
      final form = tester.widget<AssessmentFormScreen>(
        find.byType(AssessmentFormScreen),
      );
      expect(form.initialModuleId, 'dart');
      expect(find.byType(GlobalActionFabs), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
