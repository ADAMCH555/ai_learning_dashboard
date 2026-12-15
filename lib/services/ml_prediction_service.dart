import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/recommendation_engine.dart';
import '../models/assessment.dart';
import '../models/learning_module.dart';
import '../models/learning_recommendation.dart';

class MlPredictionResult {
  const MlPredictionResult({
    required this.recommendations,
    required this.isServerAvailable,
    this.modelName,
    this.modelLimitations,
    this.mae,
    this.r2,
  });

  final List<LearningRecommendation> recommendations;
  final bool isServerAvailable;
  final String? modelName;
  final String? modelLimitations;
  final double? mae;
  final double? r2;
}

class MlPredictionService {
  MlPredictionService({
    http.Client? client,
    String? baseUrl,
    this.timeout = const Duration(seconds: 3),
  }) : _client = client ?? http.Client(),
       baseUrl = baseUrl ?? defaultBaseUrl;

  static String get defaultBaseUrl {
    const configured = String.fromEnvironment('ML_API_URL');
    if (configured.isNotEmpty) return configured;
    return !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8000'
        : 'http://localhost:8000';
  }

  final http.Client _client;
  final String baseUrl;
  final Duration timeout;

  Uri _endpoint(String path) =>
      Uri.parse('${baseUrl.replaceAll(RegExp(r'/$'), '')}$path');

  Future<MlPredictionResult> generate({
    required List<LearningModule> modules,
    required List<Assessment> assessments,
  }) async {
    Map<String, dynamic>? health;
    try {
      final response = await _client.get(_endpoint('/health')).timeout(timeout);
      health = _decode(response);
      if (health['status'] != 'ok' || health['ml_available'] == false) {
        throw const FormatException('Server not ready');
      }
      _text(health, 'model');
      _text(health, 'limitations');
    } catch (_) {
      health = null;
    }

    final recommendations = await Future.wait(
      modules.map((module) async {
        final history =
            assessments.where((item) => item.moduleId == module.id).toList()
              ..sort((a, b) => a.date.compareTo(b.date));
        final metrics = computeMetrics(history);
        LearningRecommendation fallback(String cause) {
          final local = evaluateModule(module, metrics);
          return LearningRecommendation(
            moduleId: module.id,
            moduleName: module.name,
            reason: '${local.reason}\n$cause',
            priority: local.priority,
            simulationTag: 'Simulation locale (Repli)',
          );
        }

        if (history.length < 2) {
          return fallback(
            'Historique insuffisant : au moins 2 évaluations sont nécessaires au modèle ML.',
          );
        }
        if (health == null) {
          return fallback(
            'Serveur ML indisponible : règles locales utilisées.',
          );
        }
        try {
          final response = await _client
              .post(
                _endpoint('/predict'),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'module_name': module.name,
                  'average_score': metrics.average,
                  'last_score': history.last.score,
                  'trend_delta': metrics.delta,
                  'total_minutes': history.fold<int>(
                    0,
                    (sum, item) => sum + item.durationMinutes,
                  ),
                  'assessment_count': history.length,
                  'coefficient': module.coefficient,
                }),
              )
              .timeout(timeout);
          final data = _decode(response);
          final score = _number(data['predicted_next_score']);
          if (score == null || score < 0 || score > 20) {
            throw const FormatException('Invalid score');
          }
          final priority = switch (data['priority']) {
            'forte' => RecommendationPriority.forte,
            'moyenne' => RecommendationPriority.moyenne,
            'faible' => RecommendationPriority.faible,
            _ => throw const FormatException('Invalid priority'),
          };
          return LearningRecommendation(
            moduleId: module.id,
            moduleName: module.name,
            reason: _text(data, 'reason'),
            priority: priority,
            simulationTag: _text(data, 'badge'),
            predictedScore: score,
          );
        } catch (_) {
          return fallback(
            'Prédiction indisponible ou réponse invalide : règles locales utilisées.',
          );
        }
      }),
    );
    recommendations.sort(
      (a, b) => a.priority.index.compareTo(b.priority.index),
    );
    final metrics = health?['metrics'];
    return MlPredictionResult(
      recommendations: recommendations,
      isServerAvailable: health != null,
      modelName: health?['model'] as String?,
      modelLimitations: health?['limitations'] as String?,
      mae: metrics is Map ? _number(metrics['mae']) : null,
      r2: metrics is Map ? _number(metrics['r2']) : null,
    );
  }

  static Map<String, dynamic> _decode(http.Response response) {
    if (response.statusCode != 200) {
      throw const FormatException('API unavailable');
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid JSON object');
    }
    return data;
  }

  static String _text(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('Invalid $key');
    }
    return value;
  }

  static double? _number(dynamic value) =>
      value is num && value.isFinite ? value.toDouble() : null;

  void dispose() => _client.close();
}
