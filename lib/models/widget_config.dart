enum WidgetSize { small, medium, large }

enum WidgetType { singleBrick, brickList }

class WidgetConfig {
  const WidgetConfig({
    required this.id,
    required this.userId,
    required this.habitId,
    required this.size,
    required this.tapToComplete,
    required this.createdAt,
    required this.updatedAt,
    this.type = WidgetType.singleBrick,
  });

  final String id;
  final String userId;
  final String habitId;
  final WidgetSize size;
  final bool tapToComplete;
  final DateTime createdAt;
  final DateTime updatedAt;
  final WidgetType type;

  WidgetConfig copyWith({
    String? id,
    String? userId,
    String? habitId,
    WidgetSize? size,
    bool? tapToComplete,
    DateTime? createdAt,
    DateTime? updatedAt,
    WidgetType? type,
  }) {
    return WidgetConfig(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      habitId: habitId ?? this.habitId,
      size: size ?? this.size,
      tapToComplete: tapToComplete ?? this.tapToComplete,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      type: type ?? this.type,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'userId': userId,
      'habitId': habitId,
      'size': size.name,
      'type': type.name,
      'tapToComplete': tapToComplete,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory WidgetConfig.fromJson(Map<String, Object?> json) {
    return WidgetConfig(
      id: json['id'] as String,
      userId: json['userId'] as String,
      habitId: json['habitId'] as String,
      size: WidgetSize.values.firstWhere(
        (size) => size.name == json['size'],
        orElse: () => WidgetSize.medium,
      ),
      type: WidgetType.values.firstWhere(
        (type) => type.name == json['type'],
        orElse: () => WidgetType.singleBrick,
      ),
      tapToComplete: json['tapToComplete'] as bool? ?? true,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
