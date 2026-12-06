import '../models/app_settings.dart';
import '../models/message_template.dart';

class MessageService {
  MessageService({List<MessageTemplate>? templates})
    : templates = templates ?? fallbackTemplates;

  final List<MessageTemplate> templates;

  ({String title, String body}) getMessage({
    required MessageEventType eventType,
    required BuilderVoice builderVoice,
    required Map<String, Object?> context,
  }) {
    final candidates =
        templates
            .where(
              (template) =>
                  template.enabled &&
                  template.eventType == eventType &&
                  template.builderVoice == builderVoice,
            )
            .toList()
          ..sort((a, b) => b.weight.compareTo(a.weight));

    final template = candidates.isNotEmpty
        ? candidates.first
        : templates.firstWhere(
            (template) =>
                template.enabled &&
                template.eventType == eventType &&
                template.builderVoice == BuilderVoice.steady,
          );

    return (
      title: template.renderTitle(context),
      body: template.renderBody(context),
    );
  }

  static final _createdAt = DateTime(2026, 7, 4);

  static final fallbackTemplates = <MessageTemplate>[
    _template(
      id: 'steady_regular_reminder',
      eventType: MessageEventType.regularReminder,
      voice: BuilderVoice.steady,
      title: "Place today's Brick",
      body: '{brickName} is open.',
    ),
    _template(
      id: 'sarcastic_regular_reminder',
      eventType: MessageEventType.regularReminder,
      voice: BuilderVoice.sarcastic,
      title: 'Tiny task. Huge negotiations.',
      body: 'Place {brickName} before it becomes a whole personality issue.',
    ),
    _template(
      id: 'drill_regular_reminder',
      eventType: MessageEventType.regularReminder,
      voice: BuilderVoice.drill,
      title: 'Place the Brick',
      body: '{brickName}. Do it.',
    ),
    _template(
      id: 'steady_do_not_miss_two',
      eventType: MessageEventType.doNotMissTwo,
      voice: BuilderVoice.steady,
      title: 'Do not miss two',
      body: "Place today's Brick.",
    ),
    _template(
      id: 'sarcastic_do_not_miss_two',
      eventType: MessageEventType.doNotMissTwo,
      voice: BuilderVoice.sarcastic,
      title: 'The couch is getting ideas',
      body:
          'One miss is human. Two is you negotiating with the furniture again.',
    ),
    _template(
      id: 'drill_do_not_miss_two',
      eventType: MessageEventType.doNotMissTwo,
      voice: BuilderVoice.drill,
      title: 'Fix it today',
      body: 'Missed yesterday. Place {brickName}.',
    ),
  ];

  static MessageTemplate _template({
    required String id,
    required MessageEventType eventType,
    required BuilderVoice voice,
    required String title,
    required String body,
  }) {
    return MessageTemplate(
      id: id,
      eventType: eventType,
      builderVoice: voice,
      title: title,
      body: body,
      enabled: true,
      weight: 1,
      createdAt: _createdAt,
      updatedAt: _createdAt,
    );
  }
}
