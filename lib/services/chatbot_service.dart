import 'dart:convert';

import 'package:http/http.dart' as http;

import '../providers/learning_provider.dart';
import 'ml_prediction_service.dart';

class ChatMessageModel {
  const ChatMessageModel({
    required this.text,
    required this.isUser,
    this.badge,
  });
  final String text;
  final bool isUser;
  final String? badge;
}

class ChatbotService {
  ChatbotService({
    http.Client? client,
    String? baseUrl,
    this.timeout = const Duration(seconds: 25),
  }) : _client = client ?? http.Client(),
       baseUrl = baseUrl ?? MlPredictionService.defaultBaseUrl;

  final http.Client _client;
  final String baseUrl;
  final Duration timeout;

  static Map<String, dynamic> buildStudentContext(LearningProvider provider) {
    final modules = provider.modules.map((module) {
      final metrics = provider.metricsForModule(module.id);
      return <String, dynamic>{
        'module': module.name,
        'coefficient': module.coefficient,
        'average': metrics.average,
        'trend': metrics.trendLabel,
        'trend_delta': metrics.delta,
        'study_minutes': provider.durationForModule(module.id),
        'assessment_count': provider.assessmentsForModule(module.id).length,
      };
    }).toList();
    return {
      'global_average': provider.globalWeightedAverage,
      'weak_modules': modules
          .where(
            (module) =>
                module['average'] != null &&
                ((module['average'] as double) < 12 ||
                    (module['trend_delta'] as double) < -0.25),
          )
          .map((module) => module['module'])
          .toList(),
      'modules': modules,
    };
  }

  Future<ChatMessageModel> sendMessage({
    required String userMessage,
    required List<ChatMessageModel> history,
    required LearningProvider provider,
  }) async {
    final contextData = buildStudentContext(provider);
    final recent = history.skip(history.length > 6 ? history.length - 6 : 0);
    try {
      final response = await _client
          .post(
            Uri.parse('${baseUrl.replaceAll(RegExp(r'/$'), '')}/chat'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'message': userMessage.trim(),
              'history': recent
                  .map(
                    (message) => {
                      'role': message.isUser ? 'user' : 'assistant',
                      'content': message.text.length > 6000
                          ? message.text.substring(0, 6000)
                          : message.text,
                    },
                  )
                  .toList(),
              'student_context': contextData,
            }),
          )
          .timeout(timeout);
      if (response.statusCode != 200) {
        throw const FormatException('Chat unavailable');
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map<String, dynamic> ||
          data['reply'] is! String ||
          (data['reply'] as String).trim().isEmpty ||
          data['source'] is! String ||
          (data['source'] as String).trim().isEmpty) {
        throw const FormatException('Invalid chat response');
      }
      return ChatMessageModel(
        text: (data['reply'] as String).trim(),
        isUser: false,
        badge: data['source'] as String,
      );
    } catch (_) {
      return ChatMessageModel(
        text: localReply(userMessage, contextData),
        isUser: false,
        badge: 'Simulation locale (Hors ligne)',
      );
    }
  }

  static String localReply(String question, Map<String, dynamic> contextData) {
    final modules = (contextData['modules'] as List)
        .cast<Map<String, dynamic>>();
    if (modules.isEmpty) {
      return 'Ajoute un module puis une première évaluation pour construire un plan de révision adapté.';
    }
    final rated = modules.where((module) => module['average'] != null).toList();
    bool priority(Map<String, dynamic> module) =>
        (module['average'] as num) < 12 ||
        (module['trend_delta'] as num) < -0.25;
    rated.sort((a, b) {
      if (priority(a) != priority(b)) return priority(a) ? -1 : 1;
      return (a['average'] as num).compareTo(b['average'] as num);
    });
    if (rated.isEmpty) {
      return 'Aucun module n’a encore de note. Commence par un quiz de diagnostic dans un module, puis enregistre le résultat.';
    }
    final query = question.toLowerCase();
    final target = modules.firstWhere(
      (module) => query.contains((module['module'] as String).toLowerCase()),
      orElse: () => rated.first,
    );
    if (target['average'] == null) {
      return '${target['module']} n’a pas encore de note. Fais un premier quiz de diagnostic avant d’évaluer ta progression.';
    }
    final summary =
        '${target['module']} : moyenne ${(target['average'] as num).toStringAsFixed(1)}/20, '
        '${(target['trend'] as String).toLowerCase()}, ${target['study_minutes']} min d’étude enregistrées.';
    if (query.contains('plan') ||
        query.contains('3 jours') ||
        query.contains('programme')) {
      return '$summary\nPlan proposé sur 3 jours :\n'
          '1. Jour 1 : 25 min pour relire les notions et repérer les erreurs.\n'
          '2. Jour 2 : 30 min d’exercices ciblés, puis correction expliquée.\n'
          '3. Jour 3 : un quiz de 15 min ; enregistrer le résultat et ajuster le plan.';
    }
    if (query.contains('progression') || query.contains('tendance')) {
      final delta = target['trend_delta'] as num;
      final observation = (target['assessment_count'] as int) < 2
          ? 'Une seule note ne permet pas encore de mesurer une tendance.'
          : 'Écart entre les deux dernières notes : ${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)} point(s).';
      return '$summary\n$observation\nReprends les erreurs de la dernière séance, puis vérifie les acquis avec un court quiz.';
    }
    return '$summary\nCommence par ce module : les notes sous 12/20 ou en baisse sont prioritaires, puis la moyenne la plus basse.\n'
        '1. Refaire deux exercices de la dernière séance.\n'
        '2. Corriger et expliquer chaque erreur.\n'
        '3. Faire un court quiz et enregistrer le résultat.';
  }

  void dispose() => _client.close();
}
