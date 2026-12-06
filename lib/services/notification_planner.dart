import '../models/app_settings.dart';
import '../models/habit.dart';
import '../models/habit_completion.dart';
import 'habit_progress_service.dart';

enum ReminderPlanKind { regular, doNotMissTwo }

class ReminderPlan {
  const ReminderPlan({
    required this.habit,
    required this.weekdays,
    required this.time,
    required this.kind,
    required this.skipToday,
  });

  final Habit habit;
  final List<int> weekdays;
  final DateTime? time;
  final ReminderPlanKind kind;
  final bool skipToday;
}

class NotificationPlanner {
  const NotificationPlanner._();

  static List<ReminderPlan> plansFor({
    required AppSettings settings,
    required List<Habit> habits,
    required List<HabitCompletion> completions,
    required DateTime now,
  }) {
    if (!settings.notificationsEnabled) return const [];
    final plans = <ReminderPlan>[];
    for (final habit in habits) {
      if (_shouldScheduleRegular(habit)) {
        plans.add(
          ReminderPlan(
            habit: habit,
            weekdays: weekdaysFor(habit),
            time: null,
            kind: ReminderPlanKind.regular,
            skipToday: _shouldSkipToday(habit, completions, now),
          ),
        );
      }
      final smartReminderTime = _doNotMissTwoReminderTime(
        habit,
        completions,
        now,
      );
      if (smartReminderTime != null) {
        plans.add(
          ReminderPlan(
            habit: habit,
            weekdays: const [],
            time: smartReminderTime,
            kind: ReminderPlanKind.doNotMissTwo,
            skipToday: false,
          ),
        );
      }
    }
    return plans;
  }

  static List<int> weekdaysFor(Habit habit) {
    switch (habit.frequency) {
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
        return [habit.weeklyDueWeekday];
      case HabitFrequency.custom:
        return habit.selectedWeekdays;
    }
  }

  static bool _shouldScheduleRegular(Habit habit) {
    return habit.status == HabitStatus.active && habit.reminderEnabled;
  }

  static DateTime? _doNotMissTwoReminderTime(
    Habit habit,
    List<HabitCompletion> completions,
    DateTime now,
  ) {
    if (habit.status != HabitStatus.active ||
        !habit.reminderEnabled ||
        !habit.smartReminderEnabled) {
      return null;
    }
    final today = HabitProgressService.dateOnly(now);
    final todayNoon = _noon(today);
    final candidates = <DateTime>[];

    if (now.isBefore(todayNoon) &&
        HabitProgressService.isDue(habit, today) &&
        !HabitProgressService.isCompleted(habit.id, today, completions)) {
      candidates.add(today);
    }

    final nextDue = _nextDueDateAfter(habit, today);
    if (nextDue != null) candidates.add(nextDue);

    for (final candidate in candidates) {
      if (HabitProgressService.isCompleted(habit.id, candidate, completions)) {
        continue;
      }
      final previousDue = _previousDueDateBefore(habit, candidate);
      if (previousDue == null || previousDue.isAfter(today)) continue;
      if (HabitProgressService.isCompleted(
        habit.id,
        previousDue,
        completions,
      )) {
        continue;
      }
      final reminderTime = _noon(candidate);
      if (candidate == today && !now.isBefore(reminderTime)) continue;
      return reminderTime;
    }
    return null;
  }

  static bool _shouldSkipToday(
    Habit habit,
    List<HabitCompletion> completions,
    DateTime now,
  ) {
    final today = HabitProgressService.dateOnly(now);
    if (!HabitProgressService.isDue(habit, today)) return false;
    if (!HabitProgressService.isCompleted(habit.id, today, completions)) {
      return false;
    }
    return true;
  }

  static DateTime? _nextDueDateAfter(Habit habit, DateTime date) {
    for (var offset = 1; offset <= 14; offset++) {
      final candidate = date.add(Duration(days: offset));
      if (HabitProgressService.isDue(habit, candidate)) return candidate;
    }
    return null;
  }

  static DateTime? _previousDueDateBefore(Habit habit, DateTime date) {
    final created = HabitProgressService.dateOnly(habit.createdAt);
    for (var offset = 1; offset <= 14; offset++) {
      final candidate = date.subtract(Duration(days: offset));
      if (candidate.isBefore(created)) return null;
      if (HabitProgressService.isDue(habit, candidate)) return candidate;
    }
    return null;
  }

  static DateTime _noon(DateTime date) {
    return DateTime(date.year, date.month, date.day, 12);
  }
}
