import 'package:flutter/material.dart';

import '../../models/habit.dart';
import '../../models/app_settings.dart';
import '../../services/brick_milestones.dart';
import '../../services/habit_progress_service.dart';
import '../../services/habit_visuals.dart';
import '../../shared/widgets/brick_components.dart';
import '../../shared/widgets/completion_history_sheet.dart';
import '../../shared/widgets/log_brick_menu.dart';
import '../../shared/widgets/profile_circle_button.dart';
import '../../shared/widgets/progress_components.dart';
import '../../state/brick_scope.dart';
import '../../theme/brick_theme.dart';
import '../habits/home_screen.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  static const routeName = '/progress';

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  late var _visibleMonth = DateTime.now();
  var _didSetInitialMonth = false;
  int? _selectedMilestoneCount;

  void _handleNav(BuildContext context, int index) {
    switch (index) {
      case 0:
        Navigator.of(context).pushReplacementNamed(HomeScreen.routeName);
        break;
      case 1:
        break;
      case 2:
        showLogBrickMenu(context);
        break;
    }
  }

  void _showDayDetails(BuildContext context, DateTime date) {
    showCompletionHistorySheet(context: context, date: date);
  }

  @override
  Widget build(BuildContext context) {
    final state = BrickScope.watch(context);

    if (!state.isLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final habits = state.activeHabits;
    final statsByHabit = {
      for (final habit in habits) habit: state.statsFor(habit),
    };
    final totalPlaced = HabitProgressService.totalPlacedAcross(
      statsByHabit.values,
    );
    final selectedMilestone =
        _selectedMilestoneCount ?? _defaultMilestoneSelection(totalPlaced);
    final primaryHabit = habits.isEmpty ? null : habits.first;
    final primaryStats = primaryHabit == null
        ? null
        : statsByHabit[primaryHabit];

    if (!_didSetInitialMonth) {
      _visibleMonth = state.today;
      _didSetInitialMonth = true;
    }

    return Scaffold(
      bottomNavigationBar: BrickBottomNav(
        selectedIndex: 1,
        onTap: (index) => _handleNav(context, index),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Progress',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Foundation progress, streaks, and bricks placed.',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: BrickColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                const ProfileCircleButton(),
              ],
            ),
            const SizedBox(height: 24),
            _BricksPlacedOverview(
              habits: habits,
              statsByHabit: statsByHabit,
              totalPlaced: totalPlaced,
            ),
            const SizedBox(height: 18),
            _BuildTimelineCard(
              totalPlaced: totalPlaced,
              selectedCount: selectedMilestone,
              voice: state.builderVoice,
              onSelected: (count) {
                setState(() => _selectedMilestoneCount = count);
              },
            ),
            const SizedBox(height: 18),
            _MilestoneDetailCard(
              totalPlaced: totalPlaced,
              selectedCount: selectedMilestone,
              voice: state.builderVoice,
            ),
            const SizedBox(height: 18),
            _FoundationsCard(habits: habits, statsByHabit: statsByHabit),
            if (primaryStats != null) ...[
              const SizedBox(height: 18),
              HabitCalendar(
                days: state.calendarDaysFor(primaryHabit!, _visibleMonth),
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
                onDayTap: (day) => _showDayDetails(context, day.date),
                helperText:
                    'Tap a scheduled day from the last 7 days to add or remove a brick.',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BricksPlacedOverview extends StatelessWidget {
  const _BricksPlacedOverview({
    required this.habits,
    required this.statsByHabit,
    required this.totalPlaced,
  });

  final List<Habit> habits;
  final Map<Habit, HabitStats> statsByHabit;
  final int totalPlaced;

  @override
  Widget build(BuildContext context) {
    return BrickCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Bricks placed', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$totalPlaced',
                style: Theme.of(context).textTheme.displayLarge,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Across ${habits.length} ${habits.length == 1 ? 'foundation' : 'foundations'}',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: BrickColors.muted),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _FoundationBrickBar(habits: habits, statsByHabit: statsByHabit),
          const SizedBox(height: 20),
          if (habits.isEmpty)
            Text(
              'Create one brick to see foundation progress.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            for (final habit in habits) ...[
              _DistributionRow(
                habit: habit,
                placed: statsByHabit[habit]?.totalPlaced ?? 0,
              ),
              if (habit != habits.last) const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _FoundationBrickBar extends StatelessWidget {
  const _FoundationBrickBar({required this.habits, required this.statsByHabit});

  final List<Habit> habits;
  final Map<Habit, HabitStats> statsByHabit;

  @override
  Widget build(BuildContext context) {
    if (habits.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 3.0;
        final segmentCount = habits.length;
        final availableWidth = (constraints.maxWidth - gap * (segmentCount - 1))
            .clamp(0.0, double.infinity)
            .toDouble();
        final counts = [
          for (final habit in habits) statsByHabit[habit]?.totalPlaced ?? 0,
        ];
        final widths = _segmentWidths(
          counts: counts,
          availableWidth: availableWidth,
        );

        return SizedBox(
          height: 34,
          child: Row(
            children: [
              for (var index = 0; index < habits.length; index++) ...[
                _FoundationBrickSegment(
                  habit: habits[index],
                  count: counts[index],
                  width: widths[index],
                ),
                if (index != habits.length - 1) const SizedBox(width: gap),
              ],
            ],
          ),
        );
      },
    );
  }

  List<double> _segmentWidths({
    required List<int> counts,
    required double availableWidth,
  }) {
    if (counts.isEmpty) return const [];
    if (availableWidth <= 0) return List.filled(counts.length, 0);

    final total = counts.fold<int>(0, (sum, count) => sum + count);
    if (total == 0) {
      return List.filled(counts.length, availableWidth / counts.length);
    }

    const minimumVisibleWidth = 18.0;
    final reservedWidth = minimumVisibleWidth * counts.length;
    if (reservedWidth >= availableWidth) {
      return List.filled(counts.length, availableWidth / counts.length);
    }

    final proportionalWidth = availableWidth - reservedWidth;
    return [
      for (final count in counts)
        minimumVisibleWidth +
            (count > 0 ? proportionalWidth * count / total : 0),
    ];
  }
}

class _FoundationBrickSegment extends StatelessWidget {
  const _FoundationBrickSegment({
    required this.habit,
    required this.count,
    required this.width,
  });

  final Habit habit;
  final int count;
  final double width;

  @override
  Widget build(BuildContext context) {
    final active = count > 0;
    final color = HabitVisuals.colorForKey(habit.colorKey);
    return SizedBox(
      key: ValueKey('foundation-segment-${habit.id}'),
      width: width,
      height: 34,
      child: CustomPaint(
        painter: _FoundationBrickPainter(color: color, active: active),
      ),
    );
  }
}

class _FoundationBrickPainter extends CustomPainter {
  const _FoundationBrickPainter({required this.color, required this.active});

  final Color color;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final rect = Offset.zero & size;
    final radius = (size.shortestSide / 2).clamp(0.0, 5.0).toDouble();
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final fill = active ? color : BrickColors.background.withValues(alpha: .88);
    final border = active ? color.withValues(alpha: .5) : BrickColors.border;

    final basePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(fill, BrickColors.surface, active ? .22 : .45) ?? fill,
          fill,
          Color.lerp(fill, BrickColors.charcoal, active ? .10 : .03) ?? fill,
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, basePaint);

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = border;
    final borderInset = (size.shortestSide * .08).clamp(0.0, .5).toDouble();
    canvas.drawRRect(rrect.deflate(borderInset), borderPaint);

    final highlightPaint = Paint()
      ..color = BrickColors.surface.withValues(alpha: active ? .34 : .72)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    final horizontalInset = size.width < 12 ? size.width * .22 : 6.0;
    if (size.width > horizontalInset * 2) {
      canvas.drawLine(
        Offset(horizontalInset, 5),
        Offset(size.width - horizontalInset, 5),
        highlightPaint,
      );
    }

    final seamPaint = Paint()
      ..color = BrickColors.charcoal.withValues(alpha: active ? .12 : .08)
      ..strokeWidth = 1;
    final seamCount = (size.width / 44).floor().clamp(0, 4);
    for (var index = 1; index <= seamCount; index++) {
      final x = size.width * index / (seamCount + 1);
      canvas.drawLine(Offset(x, 8), Offset(x, size.height - 5), seamPaint);
    }
  }

  @override
  bool shouldRepaint(_FoundationBrickPainter oldDelegate) {
    return color != oldDelegate.color || active != oldDelegate.active;
  }
}

class _DistributionRow extends StatelessWidget {
  const _DistributionRow({required this.habit, required this.placed});

  final Habit habit;
  final int placed;

  @override
  Widget build(BuildContext context) {
    final active = placed > 0;
    final color = HabitVisuals.colorForKey(habit.colorKey);
    return Row(
      children: [
        _FoundationChip(
          icon: HabitVisuals.iconForKey(habit.iconKey),
          color: color,
          active: active,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            habit.identityText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
        Text(
          '$placed',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: active ? BrickColors.charcoal : BrickColors.muted,
          ),
        ),
      ],
    );
  }
}

class _FoundationChip extends StatelessWidget {
  const _FoundationChip({
    required this.icon,
    required this.color,
    required this.active,
  });

  final IconData icon;
  final Color color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: active
            ? color.withValues(alpha: .28)
            : BrickColors.background.withValues(alpha: .9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active ? color.withValues(alpha: .38) : BrickColors.border,
        ),
      ),
      child: Icon(
        icon,
        size: 21,
        color: active ? _readableTint(color) : BrickColors.muted,
      ),
    );
  }
}

Color _readableTint(Color color) {
  if (ThemeData.estimateBrightnessForColor(color) == Brightness.light) {
    return Color.lerp(color, BrickColors.charcoal, .42) ?? BrickColors.charcoal;
  }
  return color;
}

class _BuildTimelineCard extends StatelessWidget {
  const _BuildTimelineCard({
    required this.totalPlaced,
    required this.selectedCount,
    required this.voice,
    required this.onSelected,
  });

  final int totalPlaced;
  final int selectedCount;
  final BuilderVoice voice;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final counts = _timelineCountsFor(totalPlaced);
    return BrickCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Build timeline', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            '$totalPlaced total brick${totalPlaced == 1 ? '' : 's'} placed',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: BrickColors.muted),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var index = 0; index < counts.length; index++) ...[
                  _MilestoneTimelineItem(
                    count: counts[index],
                    totalPlaced: totalPlaced,
                    selected: counts[index] == selectedCount,
                    voice: voice,
                    onTap: () => onSelected(counts[index]),
                    onPreview: () {
                      onSelected(counts[index]);
                      final presentation = BrickMilestones.presentationFor(
                        count: counts[index],
                        voice: voice,
                      );
                      _showBuildingPreview(
                        context,
                        asset: presentation.imageAsset,
                        title: _compactMilestoneTitle(presentation.title),
                        count: counts[index],
                      );
                    },
                  ),
                  if (index != counts.length - 1)
                    _MilestoneConnector(
                      completed: totalPlaced >= counts[index + 1],
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneTimelineItem extends StatelessWidget {
  const _MilestoneTimelineItem({
    required this.count,
    required this.totalPlaced,
    required this.selected,
    required this.voice,
    required this.onTap,
    required this.onPreview,
  });

  final int count;
  final int totalPlaced;
  final bool selected;
  final BuilderVoice voice;
  final VoidCallback onTap;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    final completed = totalPlaced >= count;
    final presentation = BrickMilestones.presentationFor(
      count: count,
      voice: voice,
    );
    final label = _compactMilestoneTitle(presentation.title);
    return SizedBox(
      width: 88,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
            decoration: BoxDecoration(
              color: selected
                  ? BrickColors.softSage.withValues(alpha: .42)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? BrickColors.sage : Colors.transparent,
              ),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 22,
                  child: completed
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: BrickColors.sage,
                          size: 22,
                        )
                      : Icon(
                          Icons.lock_outline_rounded,
                          color: BrickColors.muted.withValues(alpha: .62),
                          size: 18,
                        ),
                ),
                const SizedBox(height: 6),
                _MilestoneThumb(
                  asset: presentation.imageAsset,
                  completed: completed,
                  selected: selected,
                  count: count,
                  onTap: onPreview,
                ),
                const SizedBox(height: 8),
                Text(
                  '$count',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: completed || selected
                        ? BrickColors.charcoal
                        : BrickColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: completed || selected
                        ? BrickColors.charcoal
                        : BrickColors.muted,
                    height: 1.05,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MilestoneConnector extends StatelessWidget {
  const _MilestoneConnector({required this.completed});

  final bool completed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      height: 82,
      child: Center(
        child: Container(
          height: 2,
          decoration: BoxDecoration(
            color: completed
                ? BrickColors.sage.withValues(alpha: .7)
                : BrickColors.border,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
    );
  }
}

class _MilestoneThumb extends StatelessWidget {
  const _MilestoneThumb({
    required this.asset,
    required this.completed,
    required this.selected,
    required this.count,
    required this.onTap,
  });

  final String asset;
  final bool completed;
  final bool selected;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(asset, fit: BoxFit.cover);
    return Tooltip(
      message: 'Preview $count-brick build',
      child: Semantics(
        button: true,
        label: 'Preview $count-brick build',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 58,
                height: 58,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: BrickColors.surface,
                  border: Border.all(
                    color: selected
                        ? BrickColors.sage
                        : completed
                        ? BrickColors.sage.withValues(alpha: .5)
                        : BrickColors.border,
                  ),
                ),
                child: ClipOval(
                  child: completed || selected
                      ? image
                      : ColorFiltered(
                          colorFilter: const ColorFilter.mode(
                            Color(0xFFE9E5DD),
                            BlendMode.saturation,
                          ),
                          child: Opacity(opacity: .58, child: image),
                        ),
                ),
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: BrickColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: BrickColors.border),
                  ),
                  child: const Icon(
                    Icons.open_in_full_rounded,
                    size: 11,
                    color: BrickColors.charcoal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MilestoneDetailCard extends StatelessWidget {
  const _MilestoneDetailCard({
    required this.totalPlaced,
    required this.selectedCount,
    required this.voice,
  });

  final int totalPlaced;
  final int selectedCount;
  final BuilderVoice voice;

  @override
  Widget build(BuildContext context) {
    final presentation = BrickMilestones.presentationFor(
      count: selectedCount,
      voice: voice,
    );
    final progress = totalPlaced.clamp(0, selectedCount);
    final remaining = (selectedCount - progress).clamp(0, selectedCount);
    final completed = totalPlaced >= selectedCount;
    final fraction = selectedCount == 0 ? 0.0 : progress / selectedCount;
    final title = _compactMilestoneTitle(presentation.title);

    return BrickCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            completed ? 'Completed build' : 'Current build',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Tooltip(
                message: 'Preview current build',
                child: Semantics(
                  button: true,
                  label: 'Preview current build',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _showBuildingPreview(
                      context,
                      asset: presentation.imageAsset,
                      title: title,
                      count: selectedCount,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        width: 126,
                        height: 92,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              presentation.imageAsset,
                              fit: BoxFit.cover,
                              filterQuality: FilterQuality.high,
                            ),
                            Align(
                              alignment: Alignment.bottomRight,
                              child: Container(
                                width: 30,
                                height: 30,
                                margin: const EdgeInsets.all(7),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: BrickColors.surface.withValues(
                                    alpha: .90,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.open_in_full_rounded,
                                  size: 16,
                                  color: BrickColors.charcoal,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$progress / $selectedCount bricks',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: BrickColors.sage,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      presentation.line,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: fraction.clamp(0.0, 1.0),
                        minHeight: 8,
                        backgroundColor: BrickColors.background,
                        color: BrickColors.sage,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      completed
                          ? 'Built.'
                          : '$remaining brick${remaining == 1 ? '' : 's'} to $title',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: BrickColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> _showBuildingPreview(
  BuildContext context, {
  required String asset,
  required String title,
  required int count,
}) {
  return Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 240),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (context, animation, secondaryAnimation) {
        return _BuildingPreviewScreen(asset: asset, title: title, count: count);
      },
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: .97, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}

class _BuildingPreviewScreen extends StatelessWidget {
  const _BuildingPreviewScreen({
    required this.asset,
    required this.title,
    required this.count,
  });

  final String asset;
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F0E7),
      body: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            boundaryMargin: const EdgeInsets.all(80),
            child: Center(
              child: Image.asset(
                asset,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
              ),
            ),
          ),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: .18),
                    Colors.transparent,
                    Colors.transparent,
                    Colors.black.withValues(alpha: .34),
                  ],
                  stops: const [0, .16, .70, 1],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: IconButton.filled(
                      tooltip: 'Close preview',
                      onPressed: () => Navigator.of(context).pop(),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: .58),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 300),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: .58),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(color: Colors.white),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '$count brick${count == 1 ? '' : 's'}',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: Colors.white.withValues(
                                        alpha: .78,
                                      ),
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FoundationsCard extends StatelessWidget {
  const _FoundationsCard({required this.habits, required this.statsByHabit});

  final List<Habit> habits;
  final Map<Habit, HabitStats> statsByHabit;

  @override
  Widget build(BuildContext context) {
    return BrickCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Foundations', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          if (habits.isEmpty)
            Text(
              'Your 66-brick foundations will appear here.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            for (final habit in habits) ...[
              _FoundationRow(habit: habit, stats: statsByHabit[habit]!),
              if (habit != habits.last) const Divider(height: 28),
            ],
        ],
      ),
    );
  }
}

class _FoundationRow extends StatelessWidget {
  const _FoundationRow({required this.habit, required this.stats});

  final Habit habit;
  final HabitStats stats;

  @override
  Widget build(BuildContext context) {
    final target = HabitProgressService.foundationTargetFor(stats.totalPlaced);
    final placed = HabitProgressService.foundationProgressTowardTarget(stats);
    final remaining = HabitProgressService.foundationRemainingTowardTarget(
      stats,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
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
                  const SizedBox(height: 2),
                  Text(
                    'Building: ${habit.identityText}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            Text(
              '$placed / $target',
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ],
        ),
        const SizedBox(height: 10),
        FoundationProgressLine(
          placed: placed,
          total: target,
          color: HabitVisuals.colorForKey(habit.colorKey),
        ),
        const SizedBox(height: 8),
        Text(
          target == 66
              ? '$remaining bricks to foundation'
              : '$remaining bricks to $target',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

int _defaultMilestoneSelection(int totalPlaced) {
  for (final count in _timelineCountsFor(totalPlaced)) {
    if (totalPlaced <= count) return count;
  }
  return HabitProgressService.foundationTargetFor(totalPlaced);
}

List<int> _timelineCountsFor(int totalPlaced) {
  final target = HabitProgressService.foundationTargetFor(totalPlaced);
  final counts = {
    ...BrickMilestones.milestoneCounts,
    ...HabitProgressService.foundationTargets,
    target,
  }.where((count) => count > 0).toList()..sort();
  return counts;
}

String _compactMilestoneTitle(String title) {
  final trimmed = title.trim();
  if (trimmed.endsWith('.')) return trimmed.substring(0, trimmed.length - 1);
  return trimmed;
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
