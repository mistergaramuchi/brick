import 'package:flutter/material.dart';

enum HabitFrequency { daily, weekdays, weekly, custom }

enum HabitStatus { active, paused, archived }

class Habit {
  static const textMaxLength = 30;

  const Habit({
    required this.id,
    required this.userId,
    required this.actionText,
    required this.identityText,
    required this.frequency,
    required this.reminderEnabled,
    required this.reminderTime,
    required this.smartReminderEnabled,
    required this.streakGraceDays,
    required this.weeklyDueWeekday,
    required this.selectedWeekdays,
    required this.reminderTimes,
    required this.iconKey,
    required this.colorKey,
    required this.sortOrder,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.lastResolvedStreakBreakDate,
  });

  final String id;
  final String userId;
  final String actionText;
  final String identityText;
  final HabitFrequency frequency;
  final bool reminderEnabled;
  final TimeOfDay reminderTime;
  final bool smartReminderEnabled;
  final int streakGraceDays;
  final int weeklyDueWeekday;
  final List<int> selectedWeekdays;
  final List<TimeOfDay> reminderTimes;
  final String iconKey;
  final String colorKey;
  final int sortOrder;
  final HabitStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? lastResolvedStreakBreakDate;

  String get title {
    final normalized = actionText.trim();
    if (normalized.isEmpty) return 'Habit';
    return normalized[0].toUpperCase() + normalized.substring(1);
  }

  String get frequencyLabel {
    switch (frequency) {
      case HabitFrequency.daily:
        return 'every day';
      case HabitFrequency.weekdays:
        return 'on weekdays';
      case HabitFrequency.weekly:
        return 'every ${weekdayLabel(weeklyDueWeekday)}';
      case HabitFrequency.custom:
        return customScheduleLabel;
    }
  }

  String get customScheduleLabel {
    final days = selectedWeekdays.isEmpty
        ? _defaultWeekdaysFor(frequency, weeklyDueWeekday)
        : selectedWeekdays;
    if (days.length == 7) return 'every day';
    if (_sameDays(days, const [1, 2, 3, 4, 5])) return 'on weekdays';
    if (days.length == 1) return 'every ${weekdayLabel(days.first)}';
    return days.map(shortWeekdayLabel).join(', ');
  }

  String get identityLabel {
    final normalized = identityText.trim();
    if (normalized.isEmpty) return 'your future self';
    final lower = normalized.toLowerCase();
    if (lower.startsWith('a ') ||
        lower.startsWith('an ') ||
        lower.startsWith('the ')) {
      return normalized;
    }
    if (lower.startsWith('more ') ||
        lower == 'calmer' ||
        lower == 'stronger' ||
        lower == 'more disciplined') {
      return normalized;
    }
    if ('aeiou'.contains(lower[0])) {
      return 'an $normalized';
    }
    return 'a $normalized';
  }

  String get statement => title;

  String get supportingText {
    switch (frequency) {
      case HabitFrequency.daily:
        return 'Becoming $identityLabel. Daily brick.';
      case HabitFrequency.weekdays:
        return 'Becoming $identityLabel. Weekdays.';
      case HabitFrequency.weekly:
        return 'Becoming $identityLabel. ${weekdayLabel(weeklyDueWeekday)}.';
      case HabitFrequency.custom:
        return 'Becoming $identityLabel. $customScheduleLabel.';
    }
  }

  Habit copyWith({
    String? id,
    String? userId,
    String? actionText,
    String? identityText,
    HabitFrequency? frequency,
    bool? reminderEnabled,
    TimeOfDay? reminderTime,
    bool? smartReminderEnabled,
    int? streakGraceDays,
    int? weeklyDueWeekday,
    List<int>? selectedWeekdays,
    List<TimeOfDay>? reminderTimes,
    String? iconKey,
    String? colorKey,
    int? sortOrder,
    HabitStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? lastResolvedStreakBreakDate,
  }) {
    return Habit(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      actionText: actionText ?? this.actionText,
      identityText: identityText ?? this.identityText,
      frequency: frequency ?? this.frequency,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderTime: reminderTime ?? this.reminderTime,
      smartReminderEnabled: smartReminderEnabled ?? this.smartReminderEnabled,
      streakGraceDays: streakGraceDays ?? this.streakGraceDays,
      weeklyDueWeekday: weeklyDueWeekday ?? this.weeklyDueWeekday,
      selectedWeekdays: selectedWeekdays ?? this.selectedWeekdays,
      reminderTimes: reminderTimes ?? this.reminderTimes,
      iconKey: iconKey ?? this.iconKey,
      colorKey: colorKey ?? this.colorKey,
      sortOrder: sortOrder ?? this.sortOrder,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastResolvedStreakBreakDate:
          lastResolvedStreakBreakDate ?? this.lastResolvedStreakBreakDate,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'userId': userId,
      'actionText': actionText,
      'identityText': identityText,
      'frequency': frequency.name,
      'reminderEnabled': reminderEnabled,
      'reminderTime': _timeToJson(reminderTime),
      'smartReminderEnabled': smartReminderEnabled,
      'streakGraceDays': streakGraceDays,
      'weeklyDueWeekday': weeklyDueWeekday,
      'selectedWeekdays': selectedWeekdays,
      'reminderTimes': reminderTimes.map(_timeToJson).toList(),
      'iconKey': iconKey,
      'colorKey': colorKey,
      'sortOrder': sortOrder,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'lastResolvedStreakBreakDate': lastResolvedStreakBreakDate,
    };
  }

  factory Habit.fromJson(Map<String, Object?> json) {
    final createdAt = DateTime.parse(json['createdAt'] as String);
    final frequency = _frequencyFromJson(json['frequency'] as String?);
    final weeklyDueWeekday =
        json['weeklyDueWeekday'] as int? ?? createdAt.weekday;
    final selectedWeekdays = _weekdaysFromJson(
      json['selectedWeekdays'],
      frequency,
      weeklyDueWeekday,
    );
    final reminderTime = _timeFromJson(json['reminderTime'] as String?);
    return Habit(
      id: json['id'] as String,
      userId: json['userId'] as String,
      actionText: json['actionText'] as String,
      identityText: json['identityText'] as String,
      frequency: frequency,
      reminderEnabled: json['reminderEnabled'] as bool? ?? true,
      reminderTime: reminderTime,
      smartReminderEnabled: json['smartReminderEnabled'] as bool? ?? true,
      streakGraceDays: json['streakGraceDays'] as int? ?? 7,
      weeklyDueWeekday: weeklyDueWeekday,
      selectedWeekdays: selectedWeekdays,
      reminderTimes: _reminderTimesFromJson(
        json['reminderTimes'],
        reminderTime,
      ),
      iconKey: json['iconKey'] as String? ?? 'default',
      colorKey: json['colorKey'] as String? ?? 'sage',
      sortOrder: json['sortOrder'] as int? ?? 0,
      status: _statusFromJson(json['status'] as String?),
      createdAt: createdAt,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      lastResolvedStreakBreakDate:
          json['lastResolvedStreakBreakDate'] as String?,
    );
  }

  static String weekdayLabel(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'Monday';
      case DateTime.tuesday:
        return 'Tuesday';
      case DateTime.wednesday:
        return 'Wednesday';
      case DateTime.thursday:
        return 'Thursday';
      case DateTime.friday:
        return 'Friday';
      case DateTime.saturday:
        return 'Saturday';
      case DateTime.sunday:
        return 'Sunday';
      default:
        return 'Monday';
    }
  }

  static String shortWeekdayLabel(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'Mon';
      case DateTime.tuesday:
        return 'Tue';
      case DateTime.wednesday:
        return 'Wed';
      case DateTime.thursday:
        return 'Thu';
      case DateTime.friday:
        return 'Fri';
      case DateTime.saturday:
        return 'Sat';
      case DateTime.sunday:
        return 'Sun';
      default:
        return 'Mon';
    }
  }

  static HabitFrequency _frequencyFromJson(String? value) {
    return HabitFrequency.values.firstWhere(
      (frequency) => frequency.name == value,
      orElse: () => HabitFrequency.daily,
    );
  }

  static HabitStatus _statusFromJson(String? value) {
    return HabitStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => HabitStatus.active,
    );
  }

  static String _timeToJson(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  static TimeOfDay _timeFromJson(String? value) {
    if (value == null || !value.contains(':')) {
      return const TimeOfDay(hour: 8, minute: 0);
    }
    final parts = value.split(':');
    return TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 8,
      minute: int.tryParse(parts[1]) ?? 0,
    );
  }

  static List<int> _weekdaysFromJson(
    Object? value,
    HabitFrequency frequency,
    int weeklyDueWeekday,
  ) {
    if (value is List) {
      final parsed =
          value
              .whereType<num>()
              .map((item) => item.toInt())
              .where(
                (item) => item >= DateTime.monday && item <= DateTime.sunday,
              )
              .toSet()
              .toList()
            ..sort();
      if (parsed.isNotEmpty) return parsed;
    }
    return _defaultWeekdaysFor(frequency, weeklyDueWeekday);
  }

  static List<TimeOfDay> _reminderTimesFromJson(
    Object? value,
    TimeOfDay fallback,
  ) {
    if (value is List) {
      final parsed = [
        for (final item in value)
          if (item is String) _timeFromJson(item),
      ];
      if (parsed.isNotEmpty) return _dedupeTimes(parsed);
    }
    return [fallback];
  }

  static List<int> _defaultWeekdaysFor(
    HabitFrequency frequency,
    int weeklyDueWeekday,
  ) {
    switch (frequency) {
      case HabitFrequency.daily:
        return const [
          DateTime.monday,
          DateTime.tuesday,
          DateTime.wednesday,
          DateTime.thursday,
          DateTime.friday,
          DateTime.saturday,
          DateTime.sunday,
        ];
      case HabitFrequency.weekdays:
        return const [
          DateTime.monday,
          DateTime.tuesday,
          DateTime.wednesday,
          DateTime.thursday,
          DateTime.friday,
        ];
      case HabitFrequency.weekly:
        return [weeklyDueWeekday];
      case HabitFrequency.custom:
        return [weeklyDueWeekday];
    }
  }

  static List<TimeOfDay> _dedupeTimes(List<TimeOfDay> times) {
    final seen = <String>{};
    final result = <TimeOfDay>[];
    for (final time in times) {
      final key = _timeToJson(time);
      if (seen.add(key)) result.add(time);
    }
    result.sort((a, b) {
      final hour = a.hour.compareTo(b.hour);
      return hour == 0 ? a.minute.compareTo(b.minute) : hour;
    });
    return result;
  }

  static bool _sameDays(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    final sortedA = [...a]..sort();
    final sortedB = [...b]..sort();
    for (var index = 0; index < sortedA.length; index++) {
      if (sortedA[index] != sortedB[index]) return false;
    }
    return true;
  }
}
