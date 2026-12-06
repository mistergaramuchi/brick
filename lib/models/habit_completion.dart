enum CompletionStatus { completed, missed }

class HabitCompletion {
  const HabitCompletion({
    required this.id,
    required this.userId,
    required this.habitId,
    required this.localDate,
    required this.status,
    required this.createdAt,
    this.completedAt,
  });

  final String id;
  final String userId;
  final String habitId;
  final String localDate;
  final CompletionStatus status;
  final DateTime? completedAt;
  final DateTime createdAt;

  HabitCompletion copyWith({
    String? id,
    String? userId,
    String? habitId,
    String? localDate,
    CompletionStatus? status,
    DateTime? completedAt,
    DateTime? createdAt,
  }) {
    return HabitCompletion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      habitId: habitId ?? this.habitId,
      localDate: localDate ?? this.localDate,
      status: status ?? this.status,
      completedAt: completedAt ?? this.completedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'userId': userId,
      'habitId': habitId,
      'localDate': localDate,
      'status': status.name,
      'completedAt': completedAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory HabitCompletion.fromJson(Map<String, Object?> json) {
    return HabitCompletion(
      id: json['id'] as String,
      userId: json['userId'] as String,
      habitId: json['habitId'] as String,
      localDate: json['localDate'] as String,
      status: CompletionStatus.values.firstWhere(
        (status) => status.name == json['status'],
        orElse: () => CompletionStatus.completed,
      ),
      completedAt: json['completedAt'] == null
          ? null
          : DateTime.parse(json['completedAt'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
