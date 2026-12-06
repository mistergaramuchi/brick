import 'package:flutter/material.dart';

import '../../models/habit.dart';
import '../../shared/widgets/brick_components.dart';
import '../../shared/widgets/log_brick_menu.dart';
import '../../shared/widgets/profile_circle_button.dart';
import '../../shared/widgets/progress_components.dart';
import '../../services/brick_feedback_service.dart';
import '../../services/brick_milestones.dart';
import '../../services/habit_progress_service.dart';
import '../../services/habit_visuals.dart';
import '../../state/brick_scope.dart';
import '../../state/brick_state.dart';
import '../../theme/brick_theme.dart';
import '../auth/onboarding_screen.dart';
import '../profile/coffee_screen.dart';
import '../progress/progress_screen.dart';
import '../widgets/add_widget_screen.dart';
import 'brick_placed_screen.dart';
import 'first_habit_screen.dart';
import 'habit_details_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static const routeName = '/home';

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _shownBreakKeys = <String>{};

  void _handleNav(BuildContext context, int index) {
    switch (index) {
      case 0:
        break;
      case 1:
        Navigator.of(context).pushReplacementNamed(ProgressScreen.routeName);
        break;
      case 2:
        showLogBrickMenu(context);
        break;
    }
  }

  void _queueRestoreDialog(BuildContext context, BrickState state) {
    for (final habit in state.activeHabits) {
      final breakDate = state.unresolvedStreakBreakFor(habit);
      if (breakDate == null) continue;
      final key = '${habit.id}:${HabitProgressService.localDateKey(breakDate)}';
      if (!_shownBreakKeys.add(key)) continue;
      final availableSaves = state.streakSaves;
      final saveLabel = availableSaves == 1 ? 'streak save' : 'streak saves';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showDialog<void>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('Your streak has ended.'),
              content: Text(
                availableSaves > 0
                    ? '${habit.title} missed seven due days in a row. You have $availableSaves $saveLabel left. Use one to keep this streak alive.'
                    : '${habit.title} missed seven due days in a row. You have no streak saves left. Buy the Builder a Coffee to get another, or start a new streak.',
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    Navigator.of(dialogContext).pop();
                    await BrickScope.read(
                      context,
                    ).startNewStreak(habit.id, breakDate);
                  },
                  child: const Text('Start a New Streak'),
                ),
                FilledButton(
                  onPressed: () async {
                    Navigator.of(dialogContext).pop();
                    if (availableSaves > 0) {
                      final used = await BrickScope.read(
                        context,
                      ).useStreakSave(habit.id, breakDate);
                      if (!mounted || !used) return;
                      final remaining = BrickScope.read(context).streakSaves;
                      final remainingLabel = remaining == 1
                          ? 'streak save'
                          : 'streak saves';
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Streak saved. $remaining $remainingLabel left.',
                          ),
                        ),
                      );
                      return;
                    }

                    await Navigator.of(
                      context,
                    ).pushNamed(CoffeeScreen.routeName);
                    if (!mounted) return;
                    _shownBreakKeys.remove(key);
                    setState(() {});
                  },
                  child: Text(
                    availableSaves > 0
                        ? 'Use a Streak Save'
                        : 'Buy the Builder a Coffee',
                  ),
                ),
              ],
            );
          },
        );
      });
      return;
    }
  }

  Future<void> _toggleBrickToday(BuildContext context, String habitId) async {
    final state = BrickScope.read(context);
    final wasPlaced = state.isCompletedToday(habitId);
    if (wasPlaced) {
      final habit = state.habitById(habitId);
      final confirmed = await _confirmUnplace(context, habit?.title ?? 'Brick');
      if (confirmed != true || !context.mounted) return;
      await state.toggleTodayCompletion(habitId);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${habit?.title ?? 'Brick'} unplaced.')),
      );
      return;
    }

    final placed = await state.placeToday(habitId);
    if (placed == null || !context.mounted) return;
    await BrickFeedbackService.brickPlaced(feedback: _feedbackForStats(placed));
    if (!context.mounted) return;
    Navigator.of(
      context,
    ).pushNamed(BrickPlacedScreen.routeName, arguments: habitId);
  }

  BrickPlacementFeedback _feedbackForStats(HabitStats stats) {
    if (stats.currentStreak == 66) return BrickPlacementFeedback.foundation;
    if (BrickMilestones.isMilestoneCount(stats.currentStreak)) {
      return BrickPlacementFeedback.milestone;
    }
    return BrickPlacementFeedback.normal;
  }

  Future<bool?> _confirmUnplace(BuildContext context, String title) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Unplace this brick?'),
          content: Text('$title will be open again for today.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: BrickColors.danger,
                foregroundColor: BrickColors.surface,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Unplace'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = BrickScope.watch(context);

    if (!state.isLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (state.shouldShowOnboarding) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed(OnboardingScreen.routeName);
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final habits = state.dueHabitsToday;
    final allActiveHabits = state.activeHabits;
    final statsByHabit = {
      for (final habit in allActiveHabits) habit: state.statsFor(habit),
    };
    final summary = state.weekSummary();
    _queueRestoreDialog(context, state);

    return Scaffold(
      bottomNavigationBar: BrickBottomNav(
        selectedIndex: 0,
        onTap: (index) => _handleNav(context, index),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 26),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _greetingFor(state),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Build your future self.',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: BrickColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const ProfileCircleButton(),
              ],
            ),
            const SizedBox(height: 28),
            WeekSummaryCard(summary: summary),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Today',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Tooltip(
                  message: state.canCreateBrick
                      ? 'Add Brick'
                      : 'Archive one brick before adding another',
                  child: TextButton.icon(
                    onPressed: () {
                      if (!state.canCreateBrick) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Archive one brick before creating another.',
                            ),
                          ),
                        );
                        return;
                      }
                      Navigator.of(
                        context,
                      ).pushNamed(FirstHabitScreen.routeName);
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Brick'),
                    style: TextButton.styleFrom(
                      foregroundColor: BrickColors.sage,
                      textStyle: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (habits.isEmpty)
              BrickCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BrickIconTile(
                      icon: Icons.add_task_rounded,
                      size: 58,
                      iconSize: 28,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'No bricks due today',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      state.hasActiveHabits
                          ? 'You are clear for today.'
                          : 'Create one brick to start building your foundation.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    OutlineBrickButton(
                      label: 'Add Brick',
                      icon: Icons.add_rounded,
                      onPressed: () {
                        if (!state.canCreateBrick) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Archive one brick before creating another.',
                              ),
                            ),
                          );
                          return;
                        }
                        Navigator.of(
                          context,
                        ).pushNamed(FirstHabitScreen.routeName);
                      },
                    ),
                  ],
                ),
              )
            else
              for (final habit in habits) ...[
                HabitRowCard(
                  habit: habit,
                  stats: state.statsFor(habit),
                  onTap: () => _toggleBrickToday(context, habit.id),
                  onOpenDetails: () {
                    Navigator.of(context).pushNamed(
                      HabitDetailsScreen.routeName,
                      arguments: habit.id,
                    );
                  },
                ),
                const SizedBox(height: 16),
              ],
            if (allActiveHabits.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text('All Bricks', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 14),
              for (final habit in allActiveHabits) ...[
                _AllBrickRow(
                  habit: habit,
                  dueToday: habits.any((item) => item.id == habit.id),
                  completedToday: state.isCompletedToday(habit.id),
                  today: state.today,
                  onTap: () {
                    Navigator.of(context).pushNamed(
                      HabitDetailsScreen.routeName,
                      arguments: habit.id,
                    );
                  },
                ),
                const SizedBox(height: 10),
              ],
            ],
            const SizedBox(height: 22),
            BestStreaksCard(
              habits: allActiveHabits,
              statsByHabit: statsByHabit,
              streakSaves: state.streakSaves,
            ),
            const SizedBox(height: 18),
            _WidgetSetupCard(habits: allActiveHabits),
          ],
        ),
      ),
    );
  }
}

class _WidgetSetupCard extends StatelessWidget {
  const _WidgetSetupCard({required this.habits});

  final List<Habit> habits;

  @override
  Widget build(BuildContext context) {
    return BrickCard(
      onTap: () => Navigator.of(context).pushNamed(
        AddWidgetScreen.routeName,
        arguments: habits.isEmpty ? null : habits.first.id,
      ),
      child: Row(
        children: [
          const BrickIconTile(
            icon: Icons.widgets_outlined,
            color: BrickColors.softBlue,
            size: 54,
            iconSize: 26,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Widget', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'Place Bricks from your home screen.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: BrickColors.muted),
        ],
      ),
    );
  }
}

String _greetingFor(BrickState state) {
  final hour = state.now.hour;
  final base = hour >= 4 && hour < 12
      ? 'Good morning'
      : hour >= 12 && hour < 19
      ? 'Good afternoon'
      : 'Good evening';
  final name = state.userProfile?.displayName
      ?.trim()
      .split(RegExp(r'\s+'))
      .first;
  if (name == null || name.isEmpty) return base;
  return '$base, $name';
}

class _AllBrickRow extends StatelessWidget {
  const _AllBrickRow({
    required this.habit,
    required this.dueToday,
    required this.completedToday,
    required this.today,
    required this.onTap,
  });

  final Habit habit;
  final bool dueToday;
  final bool completedToday;
  final DateTime today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = HabitVisuals.colorForKey(habit.colorKey);
    return BrickCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          BrickIconTile(
            icon: HabitVisuals.iconForKey(habit.iconKey),
            color: color,
            size: 44,
            iconSize: 22,
            filled: completedToday,
            showCheckBadge: completedToday,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  habit.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 3),
                Text(
                  dueToday
                      ? (completedToday ? 'Due today · placed' : 'Due today')
                      : '${_scheduleSummary(habit)} · next due ${_nextDueLabel(habit, today)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: BrickColors.muted),
        ],
      ),
    );
  }
}

String _scheduleSummary(Habit habit) {
  switch (habit.frequency) {
    case HabitFrequency.daily:
      return 'Daily';
    case HabitFrequency.weekdays:
      return 'Weekdays';
    case HabitFrequency.weekly:
      return 'Weekly';
    case HabitFrequency.custom:
      return 'Custom';
  }
}

String _nextDueLabel(Habit habit, DateTime today) {
  for (var offset = 1; offset <= 30; offset++) {
    final date = today.add(Duration(days: offset));
    if (HabitProgressService.isDue(habit, date)) {
      return Habit.weekdayLabel(date.weekday);
    }
  }
  return 'soon';
}
