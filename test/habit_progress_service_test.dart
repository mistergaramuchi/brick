import 'package:brick/models/habit.dart';
import 'package:brick/models/habit_completion.dart';
import 'package:brick/models/streak_restore.dart';
import 'package:brick/services/habit_progress_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('isDue respects daily, weekdays, and weekly frequency', () {
    final monday = DateTime(2026, 7, 6);
    final saturday = DateTime(2026, 7, 11);
    final daily = _habit(frequency: HabitFrequency.daily, createdAt: monday);
    final weekdays = _habit(
      frequency: HabitFrequency.weekdays,
      createdAt: monday,
    );
    final weekly = _habit(
      frequency: HabitFrequency.weekly,
      weeklyDueWeekday: DateTime.wednesday,
      createdAt: monday,
    );

    expect(HabitProgressService.isDue(daily, saturday), true);
    expect(HabitProgressService.isDue(weekdays, saturday), false);
    expect(HabitProgressService.isDue(weekly, monday), false);
    expect(
      HabitProgressService.isDue(weekly, monday.add(const Duration(days: 2))),
      true,
    );
  });

  test('streak breaks after seven consecutive missed due dates', () {
    final habit = _habit(createdAt: DateTime(2026, 6, 1));
    final completions = [
      _completion(habit.id, DateTime(2026, 6, 1)),
      _completion(habit.id, DateTime(2026, 6, 2)),
      _completion(habit.id, DateTime(2026, 6, 10)),
    ];

    final streak = HabitProgressService.currentStreak(
      habit,
      completions,
      DateTime(2026, 6, 10),
      const [],
    );

    expect(streak, 1);
  });

  test('completion stats and week dots are derived from completions', () {
    final habit = _habit(createdAt: DateTime(2026, 6, 29));
    final completions = [
      _completion(habit.id, DateTime(2026, 6, 29)),
      _completion(habit.id, DateTime(2026, 6, 30)),
      _completion(habit.id, DateTime(2026, 7, 1)),
    ];

    final stats = HabitProgressService.statsFor(
      habit,
      completions,
      DateTime(2026, 7, 1),
      const [],
    );

    expect(stats.currentStreak, 3);
    expect(stats.completedToday, true);
    expect(stats.completedThisMonth, 1);
    expect(stats.weekCompletion.take(3), [true, true, true]);
    expect(stats.calendarDays.any((day) => day.selected), true);
    expect(stats.recentProgress.length, 8);
  });

  test('week summary aggregates active due habits', () {
    final write = _habit(id: 'write', createdAt: DateTime(2026, 6, 29));
    final read = _habit(id: 'read', createdAt: DateTime(2026, 6, 29));
    final completions = [
      _completion(write.id, DateTime(2026, 6, 29)),
      _completion(read.id, DateTime(2026, 6, 29)),
      _completion(write.id, DateTime(2026, 6, 30)),
    ];

    final summary = HabitProgressService.weekSummary(
      [write, read],
      completions,
      DateTime(2026, 7, 1),
      const [],
    );

    expect(summary.dueDays, 3);
    expect(summary.completedDays, 1);
    expect(summary.completionRate, 50);
    expect(summary.weekCompletion.first, true);
  });

  test('total placed accumulates across foundations', () {
    final lift = _habit(id: 'lift', createdAt: DateTime(2026, 6, 29));
    final write = _habit(id: 'write', createdAt: DateTime(2026, 6, 29));
    final completions = [
      for (var offset = 0; offset < 5; offset++) ...[
        _completion(lift.id, DateTime(2026, 6, 29 + offset)),
        _completion(write.id, DateTime(2026, 6, 29 + offset)),
      ],
    ];

    final stats = [
      HabitProgressService.statsFor(
        lift,
        completions,
        DateTime(2026, 7, 3),
        const [],
      ),
      HabitProgressService.statsFor(
        write,
        completions,
        DateTime(2026, 7, 3),
        const [],
      ),
    ];

    expect(HabitProgressService.totalPlacedAcross(stats), 10);
  });

  test('streak restore counts a missed due day as valid', () {
    final habit = _habit(createdAt: DateTime(2026, 6, 1));
    final completions = [
      _completion(habit.id, DateTime(2026, 6, 1)),
      _completion(habit.id, DateTime(2026, 6, 2)),
      _completion(habit.id, DateTime(2026, 6, 10)),
    ];
    final restores = [_restore(habit.id, DateTime(2026, 6, 9))];

    final streak = HabitProgressService.currentStreak(
      habit,
      completions,
      DateTime(2026, 6, 10),
      restores,
    );

    expect(streak, 4);
  });

  test('resolved streak break is not surfaced repeatedly', () {
    final breakDate = DateTime(2026, 6, 7);
    final habit = _habit(
      createdAt: DateTime(2026, 6, 1),
      lastResolvedStreakBreakDate: HabitProgressService.localDateKey(breakDate),
    );

    final unresolved = HabitProgressService.unresolvedStreakBreakDate(
      habit,
      const [],
      const [],
      DateTime(2026, 6, 10),
    );

    expect(unresolved, isNull);
  });

  test('calendar browsing separates visible month from actual today', () {
    final habit = _habit(createdAt: DateTime(2026, 7, 1));
    final today = DateTime(2026, 7, 2);

    final futureMonth = HabitProgressService.calendarDaysFor(
      habit,
      const [],
      DateTime(2026, 8, 1),
      today,
      const [],
    );

    expect(futureMonth.any((day) => day.selected), false);
    expect(futureMonth.any((day) => day.partial), false);

    final currentMonth = HabitProgressService.calendarDaysFor(
      habit,
      const [],
      DateTime(2026, 7, 1),
      today,
      const [],
    );

    expect(
      currentMonth
          .singleWhere((day) => day.date == DateTime(2026, 7, 2))
          .selected,
      true,
    );
    expect(
      currentMonth.where((day) => !day.inMonth).any((day) => day.partial),
      false,
    );
  });
}

Habit _habit({
  String id = 'habit_1',
  HabitFrequency frequency = HabitFrequency.daily,
  int weeklyDueWeekday = DateTime.monday,
  String? lastResolvedStreakBreakDate,
  DateTime? createdAt,
}) {
  final created = createdAt ?? DateTime(2026, 7, 1);
  return Habit(
    id: id,
    userId: 'user_1',
    actionText: 'write',
    identityText: 'writer',
    frequency: frequency,
    reminderEnabled: true,
    reminderTime: const TimeOfDay(hour: 8, minute: 0),
    smartReminderEnabled: true,
    streakGraceDays: 7,
    weeklyDueWeekday: weeklyDueWeekday,
    selectedWeekdays: _selectedWeekdaysFor(frequency, weeklyDueWeekday),
    reminderTimes: const [TimeOfDay(hour: 8, minute: 0)],
    iconKey: 'write',
    colorKey: 'sage',
    sortOrder: 1,
    status: HabitStatus.active,
    createdAt: created,
    updatedAt: created,
    lastResolvedStreakBreakDate: lastResolvedStreakBreakDate,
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

StreakRestore _restore(String habitId, DateTime date) {
  return StreakRestore(
    id: 'restore_${HabitProgressService.localDateKey(date)}',
    habitId: habitId,
    restoredMissedDate: HabitProgressService.localDateKey(date),
    restoredAt: date,
    source: StreakRestoreSource.purchase,
    supportPurchaseId: 'purchase_1',
  );
}
