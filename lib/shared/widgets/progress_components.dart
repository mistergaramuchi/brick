import 'package:flutter/material.dart';

import '../../models/habit.dart';
import '../../services/habit_progress_service.dart';
import '../../services/habit_visuals.dart';
import '../../theme/brick_theme.dart';
import 'brick_components.dart';

class WeeklyProgressStrip extends StatelessWidget {
  const WeeklyProgressStrip({
    super.key,
    required this.completed,
    this.color = BrickColors.sage,
    this.compact = false,
  });

  final List<bool> completed;
  final Color color;
  final bool compact;

  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final preferredDotSize = compact ? 16.0 : 24.0;
        final slotWidth = constraints.maxWidth / _days.length;
        final dotSize = (slotWidth - 2).clamp(1.0, preferredDotSize).toDouble();
        return Row(
          children: [
            for (var index = 0; index < _days.length; index++)
              Expanded(
                child: Column(
                  children: [
                    Text(
                      _days[index],
                      maxLines: 1,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: BrickColors.charcoal,
                        fontSize: compact ? 10 : 12,
                      ),
                    ),
                    SizedBox(height: compact ? 7 : 10),
                    CompletionDot(
                      completed: index < completed.length && completed[index],
                      color: color,
                      size: dotSize,
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class CompletionDot extends StatelessWidget {
  const CompletionDot({
    super.key,
    required this.completed,
    this.color = BrickColors.sage,
    this.size = 24,
  });

  final bool completed;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: completed ? color : BrickColors.surface,
        shape: BoxShape.circle,
        border: Border.all(
          color: completed ? color : BrickColors.border,
          width: completed ? 0 : 1.5,
        ),
      ),
      child: completed
          ? Icon(
              Icons.check_rounded,
              color: BrickColors.surface,
              size: size * .64,
            )
          : null,
    );
  }
}

class FoundationProgressLine extends StatelessWidget {
  const FoundationProgressLine({
    super.key,
    required this.placed,
    this.total = 66,
    this.color = BrickColors.sage,
  });

  final int placed;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final filled = placed.clamp(0, total);
    final visualTotal = total <= 100 ? total : 100;
    final visualFilled = total <= 0
        ? 0
        : (filled / total * visualTotal).round().clamp(
            filled > 0 ? 1 : 0,
            visualTotal,
          );
    return LayoutBuilder(
      builder: (context, constraints) {
        final spacing = constraints.maxWidth < 340 ? 3.0 : 4.0;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (var index = 0; index < visualTotal; index++)
              Container(
                width: constraints.maxWidth < 340 ? 7 : 8,
                height: constraints.maxWidth < 340 ? 7 : 8,
                decoration: BoxDecoration(
                  color: index < visualFilled
                      ? color
                      : BrickColors.background.withValues(alpha: .9),
                  borderRadius: BorderRadius.circular(2),
                  border: Border.all(
                    color: index < visualFilled ? color : BrickColors.border,
                    width: .8,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class WeekSummaryCard extends StatelessWidget {
  const WeekSummaryCard({super.key, required this.summary});

  final WeekSummary summary;

  @override
  Widget build(BuildContext context) {
    final completedText = summary.dueDays == 0
        ? '0 / 0'
        : '${summary.completedDays} / ${summary.dueDays}';

    return BrickCard(
      child: Column(
        children: [
          Row(
            children: [
              const BrickIconTile(
                icon: Icons.trending_up_rounded,
                size: 64,
                iconSize: 34,
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'This Week',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Build your future self.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${summary.completionRate}%',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text(
                    'Foundation',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 26),
          Row(
            children: [
              Expanded(
                child: WeeklyProgressStrip(
                  completed: summary.weekCompletion,
                  compact: true,
                ),
              ),
              const SizedBox(width: 18),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    completedText,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    'bricks placed',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class BestStreaksCard extends StatelessWidget {
  const BestStreaksCard({
    super.key,
    required this.habits,
    required this.statsByHabit,
    required this.streakSaves,
  });

  final List<Habit> habits;
  final Map<Habit, HabitStats> statsByHabit;
  final int streakSaves;

  @override
  Widget build(BuildContext context) {
    final sorted = [...habits]
      ..sort(
        (a, b) => (statsByHabit[b]?.bestStreak ?? 0).compareTo(
          statsByHabit[a]?.bestStreak ?? 0,
        ),
      );
    final best = sorted.isEmpty
        ? 0
        : statsByHabit[sorted.first]?.bestStreak ?? 0;
    final saveLabel = streakSaves == 1 ? 'streak save' : 'streak saves';

    return BrickCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Streaks',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              InfoPill(
                label: '$streakSaves $saveLabel',
                icon: Icons.shield_outlined,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text('$best', style: Theme.of(context).textTheme.displayLarge),
          Text('Best streak', style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 20),
          if (sorted.isEmpty)
            Text(
              'Place bricks to build a streak.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            for (var index = 0; index < sorted.take(5).length; index++) ...[
              _BestStreakRow(
                habit: sorted[index],
                streak: statsByHabit[sorted[index]]?.bestStreak ?? 0,
              ),
              if (index < sorted.take(5).length - 1) const SizedBox(height: 14),
            ],
        ],
      ),
    );
  }
}

class _BestStreakRow extends StatelessWidget {
  const _BestStreakRow({required this.habit, required this.streak});

  final Habit habit;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final identity = habit.identityText.trim();
    final color = HabitVisuals.colorForKey(habit.colorKey);
    return Row(
      children: [
        BrickIconTile(
          icon: HabitVisuals.iconForKey(habit.iconKey),
          color: color,
          size: 44,
          iconSize: 22,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                identity.isEmpty ? habit.title : identity,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 2),
              Text(
                '$streak bricks in a row',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class HabitRowCard extends StatelessWidget {
  const HabitRowCard({
    super.key,
    required this.habit,
    required this.stats,
    required this.onTap,
    required this.onOpenDetails,
  });

  final Habit habit;
  final HabitStats stats;
  final VoidCallback onTap;
  final VoidCallback onOpenDetails;

  @override
  Widget build(BuildContext context) {
    final color = HabitVisuals.colorForKey(habit.colorKey);

    return BrickCard(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BrickIconTile(
                icon: HabitVisuals.iconForKey(habit.iconKey),
                color: color,
                filled: stats.completedToday,
                showCheckBadge: stats.completedToday,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      habit.supportingText,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 82,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: 'Brick options',
                      onPressed: onOpenDetails,
                      icon: const Icon(Icons.more_horiz_rounded),
                      color: BrickColors.muted,
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${stats.currentStreak}',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                    Text(
                      'Brick streak',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WeeklyProgressStrip(
                completed: stats.weekCompletion,
                color: color,
                compact: true,
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: InfoPill(
                  label: stats.completedToday ? 'Brick placed' : 'Place Brick',
                  icon: stats.completedToday
                      ? Icons.check_circle_rounded
                      : Icons.touch_app_outlined,
                  color: stats.completedToday ? color : BrickColors.softBlue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class MiniBrickCard extends StatelessWidget {
  const MiniBrickCard({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.completed,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color color;
  final bool completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BrickCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          BrickIconTile(
            icon: icon,
            color: completed ? BrickColors.sage : color,
            size: 44,
            iconSize: 23,
            filled: completed,
            showCheckBadge: completed,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          Text(
            completed ? 'Placed' : 'Place',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: completed ? BrickColors.sage : BrickColors.softBlue,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class WidgetPreviewFrame extends StatelessWidget {
  const WidgetPreviewFrame({
    super.key,
    required this.child,
    required this.label,
  });

  final Widget child;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 30),
          decoration: BoxDecoration(
            color: BrickColors.background,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: BrickColors.border),
          ),
          child: Center(child: child),
        ),
        const SizedBox(height: 12),
        Text(label, style: Theme.of(context).textTheme.labelLarge),
      ],
    );
  }
}

class SmallWidgetShell extends StatelessWidget {
  const SmallWidgetShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: 140, child: child);
  }
}

class MediumWidgetShell extends StatelessWidget {
  const MediumWidgetShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: 270, child: child);
  }
}

class LargeWidgetShell extends StatelessWidget {
  const LargeWidgetShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: 270, child: child);
  }
}

class InfoStatusCard extends StatelessWidget {
  const InfoStatusCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: BrickColors.background,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: BrickColors.charcoal, size: 21),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class HabitStatsStrip extends StatelessWidget {
  const HabitStatsStrip({super.key, required this.stats});

  final HabitStats stats;

  @override
  Widget build(BuildContext context) {
    return BrickCard(
      child: Row(
        children: [
          Expanded(
            child: _StatTile(
              value: '${stats.currentStreak}',
              label: 'Brick streak',
              footer: stats.currentStreak > 0 ? 'On Track' : 'Ready',
              footerIcon: Icons.layers_rounded,
            ),
          ),
          const _VerticalDivider(),
          Expanded(
            child: _StatTile(
              value: '${stats.completionRate}%',
              label: 'Foundation',
              footer: 'Last 30 Days',
            ),
          ),
          const _VerticalDivider(),
          Expanded(
            child: _StatTile(
              value: '${stats.completedThisMonth}',
              label: 'bricks placed',
              footer: 'This Month',
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
    required this.footer,
    this.footerIcon,
  });

  final String value;
  final String label;
  final String footer;
  final IconData? footerIcon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: Theme.of(context).textTheme.headlineMedium),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 10),
        if (footerIcon == null)
          Text(
            footer,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          SizedBox(
            width: double.infinity,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: InfoPill(label: footer, icon: footerIcon),
              ),
            ),
          ),
      ],
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  const _VerticalDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 82,
      width: 1,
      color: BrickColors.border,
      margin: const EdgeInsets.symmetric(horizontal: 12),
    );
  }
}

class HabitCalendar extends StatelessWidget {
  const HabitCalendar({
    super.key,
    required this.days,
    required this.monthLabel,
    this.onPrevious,
    this.onNext,
    this.onDayTap,
    this.helperText,
  });

  final List<CalendarDay> days;
  final String monthLabel;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final ValueChanged<CalendarDay>? onDayTap;
  final String? helperText;

  static const _weekDays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    return BrickCard(
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: onPrevious,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  monthLabel,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: onNext,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              for (final day in _weekDays)
                Expanded(
                  child: Text(
                    day,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: BrickColors.charcoal,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: days.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemBuilder: (context, index) {
              final day = days[index];
              final color = day.selected
                  ? BrickColors.softBlue
                  : day.completed
                  ? BrickColors.sage
                  : day.partial
                  ? BrickColors.softSage
                  : Colors.transparent;
              final textColor = day.selected || day.completed
                  ? BrickColors.surface
                  : day.inMonth
                  ? BrickColors.charcoal
                  : BrickColors.muted;

              final dateKey = HabitProgressService.localDateKey(day.date);
              return Semantics(
                label: 'Calendar day $dateKey',
                button: onDayTap != null,
                child: InkWell(
                  key: ValueKey('calendar-day-$dateKey'),
                  borderRadius: BorderRadius.circular(999),
                  onTap: onDayTap == null ? null : () => onDayTap!(day),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: day.partial
                          ? Border.all(color: BrickColors.softSage)
                          : day.completed || day.selected
                          ? null
                          : Border.all(color: Colors.transparent),
                    ),
                    child: Text(
                      day.label,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: textColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          const Wrap(
            alignment: WrapAlignment.center,
            spacing: 18,
            runSpacing: 8,
            children: [
              _LegendDot(color: BrickColors.sage, label: 'Placed'),
              _LegendDot(color: BrickColors.softSage, label: 'Missed'),
              _LegendDot(
                color: BrickColors.surface,
                label: 'Future',
                border: BrickColors.border,
              ),
            ],
          ),
          if (helperText != null) ...[
            const SizedBox(height: 12),
            Text(
              helperText!,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: BrickColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label, this.border});

  final Color color;
  final String label;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: border == null ? null : Border.all(color: border!),
          ),
        ),
        const SizedBox(width: 7),
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}
