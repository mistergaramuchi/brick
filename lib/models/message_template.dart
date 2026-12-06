import 'app_settings.dart';

enum MessageEventType {
  regularReminder,
  doNotMissTwo,
  brickPlaced,
  milestone7,
  milestone14,
  milestone30,
  milestone45,
  milestone66,
  missedDayRecovery,
  onboarding1,
  onboarding2,
  onboarding3,
  onboarding4,
}

class MessageTemplate {
  const MessageTemplate({
    required this.id,
    required this.eventType,
    required this.builderVoice,
    required this.title,
    required this.body,
    required this.enabled,
    required this.weight,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final MessageEventType eventType;
  final BuilderVoice builderVoice;
  final String title;
  final String body;
  final bool enabled;
  final int weight;
  final DateTime createdAt;
  final DateTime updatedAt;

  String renderTitle(Map<String, Object?> context) => _render(title, context);

  String renderBody(Map<String, Object?> context) => _render(body, context);

  static String _render(String value, Map<String, Object?> context) {
    var rendered = value;
    for (final entry in context.entries) {
      rendered = rendered.replaceAll('{${entry.key}}', '${entry.value ?? ''}');
    }
    return rendered;
  }
}
