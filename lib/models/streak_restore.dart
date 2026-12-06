enum StreakRestoreSource { streakSave, purchase, developer }

class StreakRestore {
  const StreakRestore({
    required this.id,
    required this.habitId,
    required this.restoredMissedDate,
    required this.restoredAt,
    required this.source,
    this.supportPurchaseId,
  });

  final String id;
  final String habitId;
  final String restoredMissedDate;
  final DateTime restoredAt;
  final StreakRestoreSource source;
  final String? supportPurchaseId;

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'habitId': habitId,
      'restoredMissedDate': restoredMissedDate,
      'restoredAt': restoredAt.toIso8601String(),
      'source': source.name,
      'supportPurchaseId': supportPurchaseId,
    };
  }

  factory StreakRestore.fromJson(Map<String, Object?> json) {
    return StreakRestore(
      id: json['id'] as String,
      habitId: json['habitId'] as String,
      restoredMissedDate: json['restoredMissedDate'] as String,
      restoredAt: DateTime.parse(json['restoredAt'] as String),
      source: StreakRestoreSource.values.firstWhere(
        (value) => value.name == json['source'],
        orElse: () => StreakRestoreSource.developer,
      ),
      supportPurchaseId: json['supportPurchaseId'] as String?,
    );
  }
}
