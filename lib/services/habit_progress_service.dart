import '../models/habit.dart';
import '../models/habit_completion.dart';
import '../models/streak_restore.dart';

class ProgressPoint {
  const ProgressPoint(this.label, this.value);

  final String label;
  final double value;
}

class CalendarDay {
  const CalendarDay({
    required this.label,
    required this.date,
    required this.inMonth,
    this.completed = false,
    this.partial = false,
    this.selected = false,
  });

  final String label;
  final DateTime date;
  final bool inMonth;
  final bool completed;
  final bool partial;
  final bool selected;
}

class HabitStats {
  const HabitStats({
    required this.totalPlaced,
    required this.currentStreak,
    required this.bestStreak,
    required this.completionRate,
    required this.completedThisMonth,
    required this.completedToday,
    required this.weekCompletion,
    required this.calendarDays,
    required this.recentProgress,
    required this.recentProgressAverage,
  });

  final int totalPlaced;
  final int currentStreak;
  final int bestStreak;
  final int completionRate;
  final int completedThisMonth;
  final bool completedToday;
  final List<bool> weekCompletion;
  final List<CalendarDay> calendarDays;
  final List<ProgressPoint> recentProgress;
  final int recentProgressAverage;
}

class WeekSummary {
  const WeekSummary({
    required this.completionRate,
    required this.completedDays,
    required this.dueDays,
    required this.weekCompletion,
  });

  final int completionRate;
  final int completedDays;
  final int dueDays;
  final List<bool> weekCompletion;
}

class HabitProgressService {
  const HabitProgressService._();

  static const foundationTargets = [
    66,
    100,
    200,
    350,
    500,
    1000,
    1500,
    2000,
    2500,
  ];

  static DateTime dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  static String localDateKey(DateTime date) {
    final normalized = dateOnly(date);
    final month = normalized.month.toString().padLeft(2, '0');
    final day = normalized.day.toString().padLeft(2, '0');
    return '${normalized.year}-$month-$day';
  }

  static bool isDue(Habit habit, DateTime date) {
    final normalized = dateOnly(date);
    final createdAt = dateOnly(habit.createdAt);
    if (normalized.isBefore(createdAt)) return false;

    switch (habit.frequency) {
      case HabitFrequency.daily:
        return true;
      case HabitFrequency.weekdays:
        return normalized.weekday >= DateTime.monday &&
            normalized.weekday <= DateTime.friday;
      case HabitFrequency.weekly:
        return normalized.weekday == habit.weeklyDueWeekday;
      case HabitFrequency.custom:
        return habit.selectedWeekdays.contains(normalized.weekday);
    }
  }

  static String readableDateLabel(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final normalized = dateOnly(date);
    return '${normalized.day} ${months[normalized.month - 1]}';
  }

  static String shortDateLabel(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final normalized = dateOnly(date);
    return '${normalized.day} ${months[normalized.month - 1]}';
  }

  static bool isCompleted(
    String habitId,
    DateTime date,
    List<HabitCompletion> completions,
  ) {
    final key = localDateKey(date);
    return completions.any(
      (completion) =>
          completion.habitId == habitId &&
          completion.localDate == key &&
          completion.status == CompletionStatus.completed,
    );
  }

  static bool isRestored(
    String habitId,
    DateTime date,
    List<StreakRestore> restores,
  ) {
    final key = localDateKey(date);
    return restores.any(
      (restore) =>
          restore.habitId == habitId && restore.restoredMissedDate == key,
    );
  }

  static HabitStats statsFor(
    Habit habit,
    List<HabitCompletion> completions,
    DateTime today,
    List<StreakRestore> restores,
  ) {
    final normalizedToday = dateOnly(today);
    final recentProgress = recentProgressFor(
      habit,
      completions,
      today,
      restores,
    );
    final average = recentProgress.isEmpty
        ? 0
        : (recentProgress
                      .map((point) => point.value)
                      .fold<double>(0, (sum, value) => sum + value) /
                  recentProgress.length *
                  100)
              .round();

    return HabitStats(
      totalPlaced: totalPlaced(habit, completions),
      currentStreak: currentStreak(habit, completions, today, restores),
      bestStreak: bestStreak(habit, completions, today, restores),
      completionRate: completionRate(habit, completions, today),
      completedThisMonth: completedThisMonth(habit, completions, today),
      completedToday: isCompleted(habit.id, normalizedToday, completions),
      weekCompletion: weekCompletion(habit, completions, today, restores),
      calendarDays: calendarDaysFor(habit, completions, today, today, restores),
      recentProgress: recentProgress,
      recentProgressAverage: average,
    );
  }

  static int currentStreak(
    Habit habit,
    List<HabitCompletion> completions,
    DateTime today,
    List<StreakRestore> restores,
  ) {
    final start = dateOnly(habit.createdAt);
    final end = dateOnly(today);
    var completedCount = 0;
    var consecutiveMissedDueDates = 0;

    for (var date = start; !date.isAfter(end); date = _nextDay(date)) {
      if (!isDue(habit, date)) continue;

      if (_isValidForStreak(habit.id, date, completions, restores)) {
        completedCount += 1;
        consecutiveMissedDueDates = 0;
      } else if (date.isBefore(end)) {
        consecutiveMissedDueDates += 1;
        if (consecutiveMissedDueDates >= habit.streakGraceDays) {
          completedCount = 0;
          consecutiveMissedDueDates = 0;
        }
      }
    }

    return completedCount;
  }

  static int totalPlaced(Habit habit, List<HabitCompletion> completions) {
    return completions.where((completion) {
      return completion.habitId == habit.id &&
          completion.status == CompletionStatus.completed;
    }).length;
  }

  static int foundationProgress(HabitStats stats) {
    return stats.totalPlaced.clamp(0, 66);
  }

  static int foundationRemaining(HabitStats stats) {
    return (66 - foundationProgress(stats)).clamp(0, 66);
  }

  static int foundationTargetFor(int totalPlaced) {
    for (final target in foundationTargets) {
      if (totalPlaced < target) return target;
    }
    final overBase = totalPlaced - foundationTargets.last;
    final steps = overBase ~/ 500 + 1;
    return foundationTargets.last + steps * 500;
  }

  static int foundationProgressTowardTarget(HabitStats stats) {
    final target = foundationTargetFor(stats.totalPlaced);
    return stats.totalPlaced.clamp(0, target);
  }

  static int foundationRemainingTowardTarget(HabitStats stats) {
    final target = foundationTargetFor(stats.totalPlaced);
    return (target - foundationProgressTowardTarget(stats)).clamp(0, target);
  }

  static int totalPlacedAcross(Iterable<HabitStats> stats) {
    return stats.fold<int>(0, (sum, item) => sum + item.totalPlaced);
  }

  static int bestStreak(
    Habit habit,
    List<HabitCompletion> completions,
    DateTime today,
    List<StreakRestore> restores,
  ) {
    final start = dateOnly(habit.createdAt);
    final end = dateOnly(today);
    var best = 0;
    var current = 0;
    var consecutiveMissedDueDates = 0;

    for (var date = start; !date.isAfter(end); date = _nextDay(date)) {
      if (!isDue(habit, date)) continue;
      if (_isValidForStreak(habit.id, date, completions, restores)) {
        current += 1;
        if (current > best) best = current;
        consecutiveMissedDueDates = 0;
      } else if (date.isBefore(end)) {
        consecutiveMissedDueDates += 1;
        if (consecutiveMissedDueDates >= habit.streakGraceDays) {
          current = 0;
          consecutiveMissedDueDates = 0;
        }
      }
    }

    return best;
  }

  static int completionRate(
    Habit habit,
    List<HabitCompletion> completions,
    DateTime today,
  ) {
    final end = dateOnly(today);
    final start = end.subtract(const Duration(days: 29));
    var dueCount = 0;
    var completedCount = 0;

    for (var date = start; !date.isAfter(end); date = _nextDay(date)) {
      if (!isDue(habit, date)) continue;
      dueCount += 1;
      if (isCompleted(habit.id, date, completions)) {
        completedCount += 1;
      }
    }

    if (dueCount == 0) return 0;
    return (completedCount / dueCount * 100).round();
  }

  static int completedThisMonth(
    Habit habit,
    List<HabitCompletion> completions,
    DateTime today,
  ) {
    final normalizedToday = dateOnly(today);
    return completions.where((completion) {
      if (completion.habitId != habit.id ||
          completion.status != CompletionStatus.completed) {
        return false;
      }
      final completedDate = DateTime.parse(completion.localDate);
      return completedDate.year == normalizedToday.year &&
          completedDate.month == normalizedToday.month;
    }).length;
  }

  static List<bool> weekCompletion(
    Habit habit,
    List<HabitCompletion> completions,
    DateTime today,
    List<StreakRestore> restores,
  ) {
    final start = startOfWeek(today);
    return [
      for (var offset = 0; offset < 7; offset++)
        _isValidForStreak(
          habit.id,
          start.add(Duration(days: offset)),
          completions,
          restores,
        ),
    ];
  }

  static List<CalendarDay> calendarDaysFor(
    Habit habit,
    List<HabitCompletion> completions,
    DateTime visibleMonth,
    DateTime today,
    List<StreakRestore> restores,
  ) {
    final month = DateTime(visibleMonth.year, visibleMonth.month);
    final nextMonth = DateTime(visibleMonth.year, visibleMonth.month + 1);
    final firstGridDate = startOfWeek(month);
    final lastMonthDay = nextMonth.subtract(const Duration(days: 1));
    final trailingDays = 7 - lastMonthDay.weekday;
    final lastGridDate = lastMonthDay.add(Duration(days: trailingDays));
    final normalizedToday = dateOnly(today);

    return [
      for (
        var date = firstGridDate;
        !date.isAfter(lastGridDate);
        date = _nextDay(date)
      )
        CalendarDay(
          label: '${date.day}',
          date: date,
          inMonth: date.month == month.month,
          completed: _isValidForStreak(habit.id, date, completions, restores),
          partial:
              date.month == month.month &&
              isDue(habit, date) &&
              date.isBefore(normalizedToday) &&
              !_isValidForStreak(habit.id, date, completions, restores),
          selected: date.month == month.month && date == normalizedToday,
        ),
    ];
  }

  static List<ProgressPoint> recentProgressFor(
    Habit habit,
    List<HabitCompletion> completions,
    DateTime today,
    List<StreakRestore> restores,
  ) {
    final currentWeekStart = startOfWeek(today);
    return [
      for (var week = 7; week >= 0; week--)
        _weekProgressPoint(
          habit,
          completions,
          currentWeekStart.subtract(Duration(days: week * 7)),
          today,
          restores,
        ),
    ];
  }

  static WeekSummary weekSummary(
    List<Habit> habits,
    List<HabitCompletion> completions,
    DateTime today,
    List<StreakRestore> restores,
  ) {
    final activeHabits = habits
        .where((habit) => habit.status == HabitStatus.active)
        .toList();
    final start = startOfWeek(today);
    final normalizedToday = dateOnly(today);
    var dueItems = 0;
    var completedItems = 0;
    var dueDays = 0;
    var completedDays = 0;
    final dots = <bool>[];

    for (var offset = 0; offset < 7; offset++) {
      final date = start.add(Duration(days: offset));
      final dueHabits = activeHabits
          .where((habit) => isDue(habit, date))
          .toList();
      final dayIsInScope = !date.isAfter(normalizedToday);
      final dayCompleted =
          dueHabits.isNotEmpty &&
          dueHabits.every(
            (habit) => _isValidForStreak(habit.id, date, completions, restores),
          );
      dots.add(dayCompleted);

      if (!dayIsInScope || dueHabits.isEmpty) continue;
      dueDays += 1;
      if (dayCompleted) completedDays += 1;
      dueItems += dueHabits.length;
      completedItems += dueHabits
          .where(
            (habit) => _isValidForStreak(habit.id, date, completions, restores),
          )
          .length;
    }

    final rate = dueItems == 0 ? 0 : (completedItems / dueItems * 100).round();
    return WeekSummary(
      completionRate: rate,
      completedDays: completedDays,
      dueDays: dueDays,
      weekCompletion: dots,
    );
  }

  static DateTime? unresolvedStreakBreakDate(
    Habit habit,
    List<HabitCompletion> completions,
    List<StreakRestore> restores,
    DateTime today,
  ) {
    final start = dateOnly(habit.createdAt);
    final end = dateOnly(today);
    var consecutiveMissedDueDates = 0;
    DateTime? latestBreakDate;

    for (var date = start; date.isBefore(end); date = _nextDay(date)) {
      if (!isDue(habit, date)) continue;

      if (_isValidForStreak(habit.id, date, completions, restores)) {
        consecutiveMissedDueDates = 0;
      } else {
        consecutiveMissedDueDates += 1;
        if (consecutiveMissedDueDates >= habit.streakGraceDays) {
          latestBreakDate = date;
          consecutiveMissedDueDates = 0;
        }
      }
    }

    if (latestBreakDate == null) return null;
    final key = localDateKey(latestBreakDate);
    if (habit.lastResolvedStreakBreakDate == key) return null;
    return latestBreakDate;
  }

  static DateTime startOfWeek(DateTime date) {
    final normalized = dateOnly(date);
    return normalized.subtract(Duration(days: normalized.weekday - 1));
  }

  static ProgressPoint _weekProgressPoint(
    Habit habit,
    List<HabitCompletion> completions,
    DateTime weekStart,
    DateTime today,
    List<StreakRestore> restores,
  ) {
    final weekEnd = weekStart.add(const Duration(days: 6));
    final end = weekEnd.isAfter(dateOnly(today)) ? dateOnly(today) : weekEnd;
    var dueCount = 0;
    var completedCount = 0;

    for (var date = weekStart; !date.isAfter(end); date = _nextDay(date)) {
      if (!isDue(habit, date)) continue;
      dueCount += 1;
      if (_isValidForStreak(habit.id, date, completions, restores)) {
        completedCount += 1;
      }
    }

    final value = dueCount == 0 ? 0.0 : completedCount / dueCount;
    return ProgressPoint(shortDateLabel(weekStart), value);
  }

  static DateTime _nextDay(DateTime date) {
    return date.add(const Duration(days: 1));
  }

  static bool _isValidForStreak(
    String habitId,
    DateTime date,
    List<HabitCompletion> completions,
    List<StreakRestore> restores,
  ) {
    return isCompleted(habitId, date, completions) ||
        isRestored(habitId, date, restores);
  }
}
