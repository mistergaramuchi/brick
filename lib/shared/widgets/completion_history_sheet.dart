import 'package:flutter/material.dart';

import '../../models/habit.dart';
import '../../services/habit_progress_service.dart';
import '../../services/habit_visuals.dart';
import '../../state/brick_scope.dart';
import '../../state/brick_state.dart';
import '../../theme/brick_theme.dart';
import 'brick_components.dart';

Future<void> showCompletionHistorySheet({
  required BuildContext context,
  required DateTime date,
  String? habitId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: BrickColors.surface,
    builder: (sheetContext) {
      return _CompletionHistorySheet(date: date, habitId: habitId);
    },
  );
}

class _CompletionHistorySheet extends StatelessWidget {
  const _CompletionHistorySheet({required this.date, this.habitId});

  final DateTime date;
  final String? habitId;

  @override
  Widget build(BuildContext context) {
    final state = BrickScope.watch(context);
    final day = HabitProgressService.dateOnly(date);
    final selectedHabit = habitId == null ? null : state.habitById(habitId);
    final habits = selectedHabit != null
        ? [selectedHabit]
        : [
            for (final habit in state.activeHabits)
              if (HabitProgressService.isDue(habit, day)) habit,
          ];

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .72,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          children: [
            Text(
              HabitProgressService.readableDateLabel(day),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              _dateStatus(state, day),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            if (habits.isEmpty)
              Text(
                'No bricks were scheduled for this day.',
                style: Theme.of(context).textTheme.bodyLarge,
              )
            else
              for (final habit in habits)
                _CompletionHistoryRow(habit: habit, date: day),
          ],
        ),
      ),
    );
  }

  String _dateStatus(BrickState state, DateTime day) {
    if (day.isAfter(state.today)) return 'Future days cannot be edited.';
    final oldestEditable = state.today.subtract(
      const Duration(days: BrickState.completionEditWindowDays),
    );
    if (day.isBefore(oldestEditable)) {
      return 'This day is read-only. Past days can be corrected for 7 days.';
    }
    return 'You can add or remove scheduled bricks for today and the previous 7 days.';
  }
}

class _CompletionHistoryRow extends StatelessWidget {
  const _CompletionHistoryRow({required this.habit, required this.date});

  final Habit habit;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final state = BrickScope.watch(context);
    final completed = state.isCompletedOn(habit.id, date);
    final editable = state.canEditCompletionOn(habit, date);
    final due = HabitProgressService.isDue(habit, date);
    final status = completed
        ? 'Placed'
        : date.isAfter(state.today)
        ? 'Future'
        : !due
        ? 'Not scheduled'
        : date == state.today
        ? 'Open'
        : 'Missed';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          BrickIconTile(
            icon: HabitVisuals.iconForKey(habit.iconKey),
            color: HabitVisuals.colorForKey(habit.colorKey),
            size: 42,
            iconSize: 21,
            filled: completed,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  habit.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  status,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: completed ? BrickColors.sage : BrickColors.muted,
                  ),
                ),
              ],
            ),
          ),
          if (editable) ...[
            const SizedBox(width: 8),
            IconButton.filledTonal(
              key: ValueKey(
                'edit-completion-${habit.id}-${HabitProgressService.localDateKey(date)}',
              ),
              tooltip: completed ? 'Remove brick' : 'Place brick',
              onPressed: () => _toggle(context, completed),
              icon: Icon(completed ? Icons.undo_rounded : Icons.check_rounded),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _toggle(BuildContext context, bool completed) async {
    if (completed) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Remove this brick?'),
            content: Text(
              'Remove ${habit.title} from ${HabitProgressService.readableDateLabel(date)}?',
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
                child: const Text('Remove Brick'),
              ),
            ],
          );
        },
      );
      if (confirmed != true || !context.mounted) return;
    }

    await BrickScope.read(context).toggleCompletionOn(habit.id, date);
  }
}
