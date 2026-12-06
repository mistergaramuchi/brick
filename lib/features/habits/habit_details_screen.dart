import 'package:flutter/material.dart';

import '../../models/habit.dart';
import '../../services/habit_progress_service.dart';
import '../../services/habit_visuals.dart';
import '../../shared/widgets/brick_components.dart';
import '../../shared/widgets/completion_history_sheet.dart';
import '../../shared/widgets/progress_components.dart';
import '../../state/brick_scope.dart';
import '../../theme/brick_theme.dart';
import '../widgets/add_widget_screen.dart';
import 'first_habit_screen.dart';
import 'home_screen.dart';

class HabitDetailsScreen extends StatefulWidget {
  const HabitDetailsScreen({super.key});

  static const routeName = '/habit-details';

  @override
  State<HabitDetailsScreen> createState() => _HabitDetailsScreenState();
}

class _HabitDetailsScreenState extends State<HabitDetailsScreen> {
  late var _visibleMonth = DateTime.now();
  var _didSetInitialMonth = false;

  Future<void> _confirmArchive(Habit habit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Archive this brick?'),
          content: Text(
            '${habit.title} will leave Home and Progress. You can restore it from Profile later.',
          ),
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
              child: const Text('Archive Brick'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    await BrickScope.read(context).archiveHabit(habit.id);
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(HomeScreen.routeName, (route) => false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${habit.title} archived.')));
  }

  Future<void> _confirmDelete(Habit habit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete this brick?'),
          content: Text(
            '${habit.title} will be permanently deleted. It will not appear in archived bricks.',
          ),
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
              child: const Text('Delete Brick'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    await BrickScope.read(context).deleteHabit(habit.id);
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(HomeScreen.routeName, (route) => false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${habit.title} deleted.')));
  }

  void _handleMenuAction(String action, Habit habit) {
    switch (action) {
      case 'edit':
        Navigator.of(
          context,
        ).pushNamed(FirstHabitScreen.routeName, arguments: habit.id);
        break;
      case 'archive':
        _confirmArchive(habit);
        break;
      case 'delete':
        _confirmDelete(habit);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = BrickScope.watch(context);
    final argument = ModalRoute.of(context)?.settings.arguments;
    final habit = state.habitById(argument is String ? argument : null);

    if (!state.isLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (habit == null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Brick not found',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 16),
                  OutlineBrickButton(
                    label: 'Back to Home',
                    onPressed: () {
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        HomeScreen.routeName,
                        (route) => false,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final stats = state.statsFor(habit);
    final color = HabitVisuals.colorForKey(habit.colorKey);
    if (!_didSetInitialMonth) {
      _visibleMonth = state.today;
      _didSetInitialMonth = true;
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 30),
          children: [
            Row(
              children: [
                AppIconButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                Expanded(
                  child: Text(
                    'Brick Details',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'More',
                  color: BrickColors.surface,
                  elevation: 8,
                  onSelected: (value) => _handleMenuAction(value, habit),
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: _MenuItem(
                        icon: Icons.edit_outlined,
                        label: 'Edit Brick',
                      ),
                    ),
                    PopupMenuItem(
                      value: 'archive',
                      child: _MenuItem(
                        icon: Icons.archive_outlined,
                        label: 'Archive Brick',
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: _MenuItem(
                        icon: Icons.delete_outline_rounded,
                        label: 'Delete Brick',
                        danger: true,
                      ),
                    ),
                  ],
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: BrickColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: BrickColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .05),
                          blurRadius: 14,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.more_horiz_rounded,
                      color: BrickColors.charcoal,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            BrickCard(
              child: Row(
                children: [
                  BrickIconTile(
                    icon: HabitVisuals.iconForKey(habit.iconKey),
                    color: color,
                    size: 74,
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          habit.statement,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '66 bricks builds the foundation.',
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(color: BrickColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _FoundationDetailsCard(habit: habit, stats: stats, color: color),
            const SizedBox(height: 18),
            BrickCard(
              onTap: () {
                Navigator.of(
                  context,
                ).pushNamed(AddWidgetScreen.routeName, arguments: habit.id);
              },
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
                        Text(
                          'Add Widget',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Put this brick on your home screen.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: BrickColors.muted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            HabitStatsStrip(stats: stats),
            const SizedBox(height: 18),
            HabitCalendar(
              days: state.calendarDaysFor(habit, _visibleMonth),
              monthLabel: _monthLabel(_visibleMonth),
              onPrevious: () {
                setState(() {
                  _visibleMonth = DateTime(
                    _visibleMonth.year,
                    _visibleMonth.month - 1,
                  );
                });
              },
              onNext: () {
                setState(() {
                  _visibleMonth = DateTime(
                    _visibleMonth.year,
                    _visibleMonth.month + 1,
                  );
                });
              },
              onDayTap: (day) {
                showCompletionHistorySheet(
                  context: context,
                  date: day.date,
                  habitId: habit.id,
                );
              },
              helperText:
                  'Tap a scheduled day from the last 7 days to add or remove a brick.',
            ),
            const SizedBox(height: 18),
            BrickCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  InfoStatusCard(
                    icon: Icons.notifications_none_rounded,
                    title: 'Reminder',
                    subtitle: habit.reminderEnabled
                        ? '${_reminderFrequencyLabel(habit)} at ${state.formatTime(context, habit.reminderTime)}.'
                        : 'Reminder is off.',
                    trailing: Text(
                      habit.reminderEnabled ? 'On' : 'Off',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: habit.reminderEnabled
                            ? BrickColors.sage
                            : BrickColors.muted,
                      ),
                    ),
                  ),
                  const Divider(indent: 20, endIndent: 20),
                  InfoStatusCard(
                    icon: Icons.schedule_rounded,
                    title: 'Do not miss two',
                    subtitle: habit.smartReminderEnabled
                        ? 'If one due day is missed and the next is open, Brick reminds you around noon.'
                        : 'Smart noon reminder is off.',
                    trailing: Text(
                      habit.smartReminderEnabled ? 'On' : 'Off',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: habit.smartReminderEnabled
                            ? BrickColors.sage
                            : BrickColors.muted,
                      ),
                    ),
                  ),
                  const Divider(indent: 20, endIndent: 20),
                  const InfoStatusCard(
                    icon: Icons.shield_outlined,
                    title: '66-brick foundation',
                    subtitle: 'Each placed brick moves the foundation forward.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _reminderFrequencyLabel(Habit habit) {
  switch (habit.frequency) {
    case HabitFrequency.daily:
      return 'Every day';
    case HabitFrequency.weekdays:
      return 'Weekdays';
    case HabitFrequency.weekly:
      return 'Every ${Habit.weekdayLabel(habit.weeklyDueWeekday)}';
    case HabitFrequency.custom:
      return habit.customScheduleLabel;
  }
}

class _FoundationDetailsCard extends StatelessWidget {
  const _FoundationDetailsCard({
    required this.habit,
    required this.stats,
    required this.color,
  });

  final Habit habit;
  final HabitStats stats;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final target = HabitProgressService.foundationTargetFor(stats.totalPlaced);
    final placed = HabitProgressService.foundationProgressTowardTarget(stats);
    final remaining = HabitProgressService.foundationRemainingTowardTarget(
      stats,
    );
    return BrickCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Foundation', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          Text(habit.title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 3),
          Text(
            'Building: ${habit.identityText}',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                '$placed / $target',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  target == 66
                      ? '$remaining bricks to foundation.'
                      : '$remaining bricks to $target.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FoundationProgressLine(placed: placed, total: target, color: color),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              InfoPill(label: 'Current streak ${stats.currentStreak}'),
              InfoPill(label: 'Best streak ${stats.bestStreak}'),
              InfoPill(label: '${stats.completedThisMonth} this month'),
              InfoPill(label: '${stats.completionRate}% rate'),
            ],
          ),
        ],
      ),
    );
  }
}

String _monthLabel(DateTime date) {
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
  return '${months[date.month - 1]} ${date.year}';
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? BrickColors.danger : BrickColors.charcoal;
    return Row(
      children: [
        Icon(icon, color: color, size: 21),
        const SizedBox(width: 12),
        Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color),
        ),
      ],
    );
  }
}
