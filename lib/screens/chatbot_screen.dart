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
                          key: ValueKey('chat-bubble-$index-${message.isUser}'),
                          margin: EdgeInsets.fromLTRB(
                            message.isUser ? 24 : 0,
                            8,
                            message.isUser ? 0 : 24,
                            8,
                          ),
                          padding: const EdgeInsets.all(16),
                          constraints: BoxConstraints(maxWidth: 640),
                          decoration: BoxDecoration(
                            color: message.isUser
                                ? colors.primaryContainer
                                : colors.surfaceContainerLow,
                            border: message.isUser
                                ? null
                                : Border.all(color: colors.outlineVariant),
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(20),
                              topRight: const Radius.circular(20),
                              bottomLeft: Radius.circular(
                                message.isUser ? 20 : 4,
                              ),
                              bottomRight: Radius.circular(
                                message.isUser ? 4 : 20,
                              ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (message.badge != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors.tertiaryContainer,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      message.badge!,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium
                                          ?.copyWith(
                                            color: colors.onTertiaryContainer,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                ),
                              SelectableText.rich(
                                message.isUser
                                    ? TextSpan(text: message.text)
                                    : _responseSpan(message.text),
                                style: Theme.of(context).textTheme.bodyLarge
                                    ?.copyWith(
                                      height: 1.55,
                                      color: message.isUser
                                          ? colors.onPrimaryContainer
                                          : colors.onSurface,
                                    ),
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

/// A small, selectable presentation subset: headings, emphasis and lists.
/// Unknown syntax remains visible rather than discarding response content.
TextSpan _responseSpan(String text) {
  final lines = text.trimRight().split('\n');
  return TextSpan(
    children: [
      for (var index = 0; index < lines.length; index++)
        _responseLine(lines[index], index == lines.length - 1),
    ],
  );
}

TextSpan _responseLine(String line, bool last) {
  final heading = RegExp(r'^\s*#{1,6}\s+(.+)$').firstMatch(line);
  final bullet = RegExp(r'^\s*[-*+]\s+(.+)$').firstMatch(line);
  final step = RegExp(
    r'^\s*(\d+[.)]|Jour\s+\d+\s*:)\s*',
    caseSensitive: false,
  ).firstMatch(line);
  final content = heading?.group(1) ?? bullet?.group(1) ?? line;
  final children = <InlineSpan>[];
  if (bullet != null) children.add(const TextSpan(text: '•  '));
  final emphasis = RegExp(r'\*\*(.+?)\*\*|__(.+?)__|`([^`]+)`');
  var offset = 0;
  for (final match in emphasis.allMatches(content)) {
    children.add(TextSpan(text: content.substring(offset, match.start)));
    children.add(
      TextSpan(
        text: match.group(1) ?? match.group(2) ?? match.group(3),
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontFamily: match.group(3) == null ? null : 'monospace',
        ),
      ),
    );
    offset = match.end;
  }
  children.add(TextSpan(text: content.substring(offset)));
  if (!last) children.add(const TextSpan(text: '\n'));
  return TextSpan(
    style: heading != null
        ? const TextStyle(
            fontSize: 18,
            height: 1.8,
            fontWeight: FontWeight.w700,
          )
        : step != null
        ? const TextStyle(height: 1.8, fontWeight: FontWeight.w600)
        : null,
    children: children,
  );
}
