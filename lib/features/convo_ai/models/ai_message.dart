enum AiMessageRole { user, assistant }

class AiMessage {
  const AiMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
    this.isError = false,
  });

  final String id;
  final AiMessageRole role;
  final String text;
  final DateTime createdAt;
  final bool isError;

  bool get isUser => role == AiMessageRole.user;
  bool get isAssistant => role == AiMessageRole.assistant;
}

class AiPromptSuggestion {
  const AiPromptSuggestion({
    required this.label,
    required this.prompt,
  });

  final String label;
  final String prompt;

  static const List<AiPromptSuggestion> defaults = [
    AiPromptSuggestion(
      label: 'Draft a quick reply',
      prompt: 'Help me write a friendly reply saying I will be 10 minutes late.',
    ),
    AiPromptSuggestion(
      label: 'Summarize a chat',
      prompt: 'How can I summarize a long group chat into action items?',
    ),
    AiPromptSuggestion(
      label: 'Brainstorm group names',
      prompt: 'Give me 5 fun group chat names for a college capstone team.',
    ),
    AiPromptSuggestion(
      label: 'Polish my message',
      prompt: 'Make this message sound more professional: "Hey can u send the file asap?"',
    ),
  ];
}
