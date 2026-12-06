import 'package:brick/models/app_settings.dart';
import 'package:brick/models/habit.dart';
import 'package:brick/models/habit_completion.dart';
import 'package:brick/services/habit_progress_service.dart';
import 'package:brick/services/notification_planner.dart';
import 'package:brick/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('notification planner returns no plans when reminders are disabled', () {
    final plans = NotificationPlanner.plansFor(
      settings: const AppSettings(notificationsEnabled: false),
      habits: [_habit(id: 'daily', frequency: HabitFrequency.daily)],
      completions: const [],
      now: DateTime(2026, 7, 1, 7),
    );

    expect(plans, isEmpty);
  });

  test('notification planner maps frequencies to scheduled weekdays', () {
    final plans = NotificationPlanner.plansFor(
      settings: const AppSettings(notificationsEnabled: true),
      habits: [
        _habit(id: 'daily', frequency: HabitFrequency.daily),
        _habit(id: 'weekdays', frequency: HabitFrequency.weekdays),
        _habit(
          id: 'weekly',
          frequency: HabitFrequency.weekly,
          weeklyDueWeekday: DateTime.thursday,
        ),
      ],
      completions: const [],
      now: DateTime(2026, 7, 1, 7),
    );
    final regularPlans = plans
        .where((plan) => plan.kind == ReminderPlanKind.regular)
        .toList();

    expect(regularPlans.map((plan) => plan.habit.id), [
      'daily',
      'weekdays',
      'weekly',
    ]);
    expect(regularPlans[0].weekdays, [
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
      DateTime.saturday,
      DateTime.sunday,
    ]);
    expect(regularPlans[1].weekdays, [
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
    ]);
    expect(regularPlans[2].weekdays, [DateTime.thursday]);
  });

  test('notification planner skips archived and reminder-disabled bricks', () {
    final plans = NotificationPlanner.plansFor(
      settings: const AppSettings(notificationsEnabled: true),
      habits: [
        _habit(id: 'active', frequency: HabitFrequency.daily),
        _habit(
          id: 'archived',
          frequency: HabitFrequency.daily,
          status: HabitStatus.archived,
        ),
        _habit(
          id: 'silent',
          frequency: HabitFrequency.daily,
          reminderEnabled: false,
        ),
      ],
      completions: const [],
      now: DateTime(2026, 7, 1, 7),
    );
    final regularPlans = plans
        .where((plan) => plan.kind == ReminderPlanKind.regular)
        .toList();

    expect(regularPlans.map((plan) => plan.habit.id), ['active']);
    expect(plans.map((plan) => plan.habit.id), isNot(contains('silent')));
  });

  test('notification planner skips today after completion before reminder', () {
    final habit = _habit(
      id: 'write',
      frequency: HabitFrequency.daily,
      reminderTime: const TimeOfDay(hour: 9, minute: 0),
    );
    final plans = NotificationPlanner.plansFor(
      settings: const AppSettings(notificationsEnabled: true),
      habits: [habit],
      completions: [_completion(habit.id, DateTime(2026, 7, 1, 8))],
      now: DateTime(2026, 7, 1, 8, 30),
    );

    final regularPlan = plans.singleWhere(
      (plan) => plan.kind == ReminderPlanKind.regular,
    );
    expect(regularPlan.skipToday, true);
  });

  test('notification planner adds do-not-miss-two noon reminder', () {
    final habit = _habit(id: 'write', frequency: HabitFrequency.daily);

    final plans = NotificationPlanner.plansFor(
      settings: const AppSettings(notificationsEnabled: true),
      habits: [habit],
      completions: const [],
      now: DateTime(2026, 7, 1, 8),
    );

    final smartPlan = plans.singleWhere(
      (plan) => plan.kind == ReminderPlanKind.doNotMissTwo,
    );
    expect(smartPlan.habit.id, 'write');
    expect(smartPlan.time, DateTime(2026, 7, 1, 12));
  });

  test(
    'notification planner schedules next do-not-miss-two if today is open',
    () {
      final habit = _habit(id: 'write', frequency: HabitFrequency.daily);

      final plans = NotificationPlanner.plansFor(
        settings: const AppSettings(notificationsEnabled: true),
        habits: [habit],
        completions: [_completion(habit.id, DateTime(2026, 6, 30, 8))],
        now: DateTime(2026, 7, 1, 8),
      );

      final smartPlan = plans.singleWhere(
        (plan) => plan.kind == ReminderPlanKind.doNotMissTwo,
      );
      expect(smartPlan.time, DateTime(2026, 7, 2, 12));
    },
  );

  test('notification planner skips do-not-miss-two after today placed', () {
    final habit = _habit(id: 'write', frequency: HabitFrequency.daily);

    final plans = NotificationPlanner.plansFor(
      settings: const AppSettings(notificationsEnabled: true),
      habits: [habit],
      completions: [
        _completion(habit.id, DateTime(2026, 6, 30, 8)),
        _completion(habit.id, DateTime(2026, 7, 1, 8)),
      ],
      now: DateTime(2026, 7, 1, 8, 30),
    );

    expect(
      plans.where((plan) => plan.kind == ReminderPlanKind.doNotMissTwo),
      isEmpty,
    );
  });

  test(
    'notification scheduler gives current-minute reminders a grace fire',
    () {
      final now = DateTime(2026, 7, 1, 12, 41, 35);

      final next = NotificationService.nextOccurrenceDate(
        weekday: DateTime.wednesday,
        time: const TimeOfDay(hour: 12, minute: 41),
        now: now,
        skipToday: false,
      );

      expect(next, DateTime(2026, 7, 1, 12, 41, 45));
    },
  );

  test('notification scheduler moves past reminders to the next due day', () {
    final now = DateTime(2026, 7, 1, 12, 43, 1);

    final next = NotificationService.nextOccurrenceDate(
      weekday: DateTime.wednesday,
      time: const TimeOfDay(hour: 12, minute: 41),
      now: now,
      skipToday: false,
    );

    expect(next, DateTime(2026, 7, 8, 12, 41));
  });
}

Habit _habit({
  required String id,
  required HabitFrequency frequency,
  int weeklyDueWeekday = DateTime.monday,
  HabitStatus status = HabitStatus.active,
  bool reminderEnabled = true,
  TimeOfDay reminderTime = const TimeOfDay(hour: 8, minute: 0),
}) {
  final created = DateTime(2026, 6, 1);
  return Habit(
    id: id,
    userId: 'user_1',
    actionText: id,
    identityText: 'builder',
    frequency: frequency,
    reminderEnabled: reminderEnabled,
    reminderTime: reminderTime,
    smartReminderEnabled: true,
    streakGraceDays: 7,
    weeklyDueWeekday: weeklyDueWeekday,
    selectedWeekdays: _selectedWeekdaysFor(frequency, weeklyDueWeekday),
    reminderTimes: [reminderTime],
    iconKey: 'brick',
    colorKey: 'sage',
    sortOrder: 1,
    status: status,
    createdAt: created,
    updatedAt: created,
  );
}

List<int> _selectedWeekdaysFor(HabitFrequency frequency, int weeklyDueWeekday) {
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

HabitCompletion _completion(String habitId, DateTime date) {
  return HabitCompletion(
    id: 'completion_${habitId}_${HabitProgressService.localDateKey(date)}',
    userId: 'user_1',
    habitId: habitId,
    localDate: HabitProgressService.localDateKey(date),
    status: CompletionStatus.completed,
    completedAt: date,
    createdAt: date,
  );
}
