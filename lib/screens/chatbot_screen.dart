import 'package:flutter/material.dart';

import '../widgets/theme_toggle_button.dart';

import 'package:provider/provider.dart';

import '../providers/learning_provider.dart';
import '../services/chatbot_service.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key, this.service});
  final ChatbotService? service;

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  late final ChatbotService _service = widget.service ?? ChatbotService();
  final _messages = <ChatMessageModel>[];
  bool _isSending = false;

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send(String text) async {
    final message = text.trim();
    if (message.isEmpty || message.length > 2000 || _isSending) return;
    final provider = context.read<LearningProvider>();
    final history = List<ChatMessageModel>.of(_messages);
    setState(() {
      _messages.add(ChatMessageModel(text: message, isUser: true));
      _isSending = true;
    });
    _controller.clear();
    _scrollToBottom();
    final reply = await _service.sendMessage(
      userMessage: message,
      history: history,
      provider: provider,
    );
    if (!mounted) return;
    setState(() {
      _messages.add(reply);
      _isSending = false;
    });
    _scrollToBottom();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    if (widget.service == null) _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final modules = context.watch<LearningProvider>().modules;
    final prompts = [
      'Quel module réviser en priorité ?',
      if (modules.isNotEmpty) 'Analyse ma progression en ${modules.first.name}',
      'Fais-moi un plan de révision sur 3 jours',
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assistant Révision IA'),
        actions: const [ThemeToggleButton()],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length + 1,
                    itemBuilder: (context, index) {
                      final message = index == 0
                          ? const ChatMessageModel(
                              text:
                                  'Bonjour ! Je suis ton assistant IA. Je peux utiliser tes moyennes et tendances actuelles pour t’aider à réviser. '
                                  'Demande-moi une priorité ou un plan de travail.\n',
                              isUser: false,
                              badge: 'Assistant pédagogique',
                            )
                          : _messages[index - 1];
                      return Align(
                        alignment: message.isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          padding: const EdgeInsets.all(14),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width < 600
                                ? 310
                                : 640,
                          ),
                          decoration: BoxDecoration(
                            color: message.isUser
                                ? colors.primaryContainer
                                : colors.tertiaryContainer,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (message.badge != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    message.badge!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: colors.onTertiaryContainer,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ),
                              SelectableText(
                                message.text,
                                style: TextStyle(color: colors.onSurface),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (_isSending)
                  const LinearProgressIndicator(
                    semanticsLabel: 'Réponse en cours',
                  ),
                const Divider(height: 1),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.2,
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: LayoutBuilder(
                      builder: (context, constraints) => SizedBox(
                        width: constraints.maxWidth,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: prompts
                              .map(
                                (prompt) => ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: constraints.maxWidth,
                                  ),
                                  child: ActionChip(
                                    label: Text(prompt, softWrap: true),
                                    onPressed: _isSending
                                        ? null
                                        : () => _send(prompt),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          minLines: 1,
                          maxLines: 4,
                          maxLength: 2000,
                          textInputAction: TextInputAction.send,
                          decoration: const InputDecoration(
                            hintText: 'Pose une question sur tes notes…',
                            counterText: '',
                          ),
                          onSubmitted: _send,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        tooltip: 'Envoyer',
                        onPressed: _isSending
                            ? null
                            : () => _send(_controller.text),
                        icon: const Icon(Icons.send),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
