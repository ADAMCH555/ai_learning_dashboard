import 'package:flutter/material.dart';

import '../widgets/theme_toggle_button.dart';

import 'package:provider/provider.dart';

import '../models/assessment.dart';
import '../providers/learning_provider.dart';

class AssessmentFormScreen extends StatefulWidget {
  const AssessmentFormScreen({
    super.key,
    this.assessment,
    this.initialModuleId,
  });

  final Assessment? assessment;
  final String? initialModuleId;

  @override
  State<AssessmentFormScreen> createState() => _AssessmentFormScreenState();
}

class _AssessmentFormScreenState extends State<AssessmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _scoreController;
  late final TextEditingController _durationController;
  String? _moduleId;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    _scoreController = TextEditingController(
      text: widget.assessment == null
          ? ''
          : widget.assessment!.score.toStringAsFixed(
              widget.assessment!.score ==
                      widget.assessment!.score.truncateToDouble()
                  ? 0
                  : 1,
            ),
    );
    _durationController = TextEditingController(
      text: widget.assessment?.durationMinutes.toString() ?? '',
    );
    _moduleId = widget.assessment?.moduleId ?? widget.initialModuleId;
    _date = widget.assessment?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _scoreController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(DateTime.now()) ? DateTime.now() : _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LearningProvider>(
      builder: (context, provider, _) {
        final modules = provider.modules;
        if (_moduleId == null && modules.isNotEmpty) {
          _moduleId = modules.first.id;
        }
        return Scaffold(
          appBar: AppBar(
            actions: const [ThemeToggleButton()],
            title: Text(
              widget.assessment == null
                  ? 'Nouvelle évaluation'
                  : 'Modifier l’évaluation',
            ),
          ),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _moduleId,
                  decoration: const InputDecoration(
                    labelText: 'Module',
                    border: OutlineInputBorder(),
                  ),
                  items: modules
                      .map(
                        (module) => DropdownMenuItem(
                          value: module.id,
                          child: Text(module.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _moduleId = value),
                  validator: (value) =>
                      value == null ||
                          !modules.any((module) => module.id == value)
                      ? 'Sélectionnez un module existant'
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _scoreController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Note /20',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'La note est obligatoire';
                    }
                    final score = double.tryParse(value.replaceAll(',', '.'));
                    if (score == null || !score.isFinite) {
                      return 'Veuillez saisir un nombre valide';
                    }
                    if (score < 0 || score > 20) {
                      return 'La note doit être comprise entre 0 et 20';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_month),
                  label: Text(
                    'Date : ${_date.day}/${_date.month}/${_date.year}',
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _durationController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Durée en minutes',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'La durée est obligatoire';
                    }
                    final duration = int.tryParse(value);
                    if (duration == null || duration <= 0) {
                      return 'La durée doit être supérieure à 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () {
                    if (!_formKey.currentState!.validate()) return;
                    final score = double.parse(
                      _scoreController.text.replaceAll(',', '.'),
                    );
                    final duration = int.parse(_durationController.text);
                    if (widget.assessment == null) {
                      provider.addAssessment(
                        moduleId: _moduleId!,
                        score: score,
                        date: _date,
                        durationMinutes: duration,
                      );
                    } else {
                      provider.updateAssessment(
                        widget.assessment!.copyWith(
                          moduleId: _moduleId,
                          score: score,
                          date: _date,
                          durationMinutes: duration,
                        ),
                      );
                    }
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.save),
                  label: const Text('Sauvegarder'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
