import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/habit.dart';
import '../../features/habits/brick_placed_screen.dart';
import '../../services/brick_feedback_service.dart';
import '../../services/brick_milestones.dart';
import '../../services/habit_progress_service.dart';
import '../../services/habit_visuals.dart';
import '../../state/brick_scope.dart';
import '../../theme/brick_theme.dart';
import 'brick_components.dart';

Future<void> showLogBrickMenu(BuildContext context) {
  final state = BrickScope.read(context);
  final bricks = List<Habit>.of(
    state.dueHabitsToday.isEmpty ? state.activeHabits : state.dueHabitsToday,
  );
  final completedIds = {
    for (final brick in bricks)
      if (state.isCompletedToday(brick.id)) brick.id,
  };

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close place brick menu',
    barrierColor: Colors.black.withValues(alpha: .18),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (dialogContext, _, _) {
      return _RadialLogBrickMenu(
        bricks: bricks,
        completedIds: completedIds,
        onToggle: (brick) async {
          final wasPlaced = state.isCompletedToday(brick.id);
          if (wasPlaced) {
            if (dialogContext.mounted) {
              Navigator.of(dialogContext).pop();
            }
            if (!context.mounted) return;
            final confirmed = await _confirmUnplace(context, brick.title);
            if (confirmed != true || !context.mounted) return;
            await state.toggleTodayCompletion(brick.id);
            if (!context.mounted) return;
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('${brick.title} unplaced.')));
            return;
          }

          final placed = await state.placeToday(brick.id);
          if (dialogContext.mounted) {
            Navigator.of(dialogContext).pop();
          }
          if (placed != null && context.mounted) {
            await BrickFeedbackService.brickPlaced(
              feedback: _feedbackForStats(placed),
            );
            if (!context.mounted) return;
            Navigator.of(
              context,
            ).pushNamed(BrickPlacedScreen.routeName, arguments: brick.id);
          }
        },
      );
    },
    transitionBuilder: (_, animation, _, child) {
      return FadeTransition(opacity: animation, child: child);
    },
  );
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

class _RadialLogBrickMenu extends StatefulWidget {
  const _RadialLogBrickMenu({
    required this.bricks,
    required this.completedIds,
    required this.onToggle,
  });

  final List<Habit> bricks;
  final Set<String> completedIds;
  final Future<void> Function(Habit brick) onToggle;

  @override
  State<_RadialLogBrickMenu> createState() => _RadialLogBrickMenuState();
}

class _RadialLogBrickMenuState extends State<_RadialLogBrickMenu>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).pop(),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = math.min(constraints.maxWidth, 560.0);
              final maxHeight = constraints.maxHeight;
              final height = widget.bricks.isEmpty
                  ? math.min(210.0, maxHeight)
                  : math.min(360.0, maxHeight);
              final compact = width < 440;
              final itemWidth = compact ? 88.0 : 100.0;
              final itemHeight = compact ? 112.0 : 118.0;

              return Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  width: width,
                  height: height,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () {},
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            if (widget.bricks.isEmpty)
                              const _EmptyLogMessage()
                            else
                              for (
                                var index = 0;
                                index < widget.bricks.length;
                                index++
                              )
                                _PositionedLogAction(
                                  animationValue: _controller.value,
                                  index: index,
                                  count: widget.bricks.length,
                                  containerWidth: width,
                                  containerHeight: height,
                                  itemWidth: itemWidth,
                                  itemHeight: itemHeight,
                                  brick: widget.bricks[index],
                                  completed: widget.completedIds.contains(
                                    widget.bricks[index].id,
                                  ),
                                  onTap: () =>
                                      widget.onToggle(widget.bricks[index]),
                                ),
                            const Positioned(
                              left: 0,
                              right: 0,
                              bottom: 18,
                              child: _MenuAnchorButton(),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PositionedLogAction extends StatelessWidget {
  const _PositionedLogAction({
    required this.animationValue,
    required this.index,
    required this.count,
    required this.containerWidth,
    required this.containerHeight,
    required this.itemWidth,
    required this.itemHeight,
    required this.brick,
    required this.completed,
    required this.onTap,
  });

  final double animationValue;
  final int index;
  final int count;
  final double containerWidth;
  final double containerHeight;
  final double itemWidth;
  final double itemHeight;
  final Habit brick;
  final bool completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final centerX = containerWidth / 2;
    final centerY = containerHeight - 56;
    final target = _targetOffset(index, count, containerWidth, itemWidth);
    final intervalStart = index * .045;
    final rawProgress = ((animationValue - intervalStart) / (1 - intervalStart))
        .clamp(0.0, 1.0);
    final progress = Curves.easeOutBack.transform(rawProgress);
    final maxX = math.max(8.0, containerWidth - itemWidth - 8);
    final maxY = math.max(8.0, containerHeight - itemHeight - 92);
    final x = (centerX + target.dx * progress - itemWidth / 2)
        .clamp(8.0, maxX)
        .toDouble();
    final y = (centerY + target.dy * progress - itemHeight / 2)
        .clamp(8.0, maxY)
        .toDouble();
    final rotation = (1 - rawProgress) * (index.isEven ? -.34 : .34);

    return Positioned(
      left: x,
      top: y,
      width: itemWidth,
      height: itemHeight,
      child: Opacity(
        opacity: rawProgress,
        child: Transform.rotate(
          angle: rotation,
          child: Transform.scale(
            scale: .82 + (.18 * rawProgress),
            child: _LogBrickAction(
              title: brick.title,
              icon: HabitVisuals.iconForKey(brick.iconKey),
              color: HabitVisuals.colorForKey(brick.colorKey),
              completed: completed,
              onTap: onTap,
            ),
          ),
        ),
      ),
    );
  }

  Offset _targetOffset(
    int index,
    int count,
    double containerWidth,
    double itemWidth,
  ) {
    final maxX = (containerWidth / 2 - itemWidth / 2 - 18).clamp(86.0, 230.0);
    final midX = maxX * .62;
    final innerX = math.min(maxX * .3, 58.0);

    final positions = switch (count) {
      1 => [const Offset(0, -178)],
      2 => [Offset(-midX, -142), Offset(midX, -142)],
      3 => [Offset(-maxX, -82), const Offset(0, -190), Offset(maxX, -82)],
      4 => [
        Offset(-maxX, -72),
        Offset(-midX, -166),
        Offset(midX, -166),
        Offset(maxX, -72),
      ],
      5 => [
        Offset(-maxX, -68),
        Offset(-midX, -158),
        const Offset(0, -220),
        Offset(midX, -158),
        Offset(maxX, -68),
      ],
      _ => [
        Offset(-maxX, -62),
        Offset(-midX, -146),
        Offset(-innerX, -220),
        Offset(innerX, -220),
        Offset(midX, -146),
        Offset(maxX, -62),
      ],
    };
    return positions[index.clamp(0, positions.length - 1)];
  }
}

class _LogBrickAction extends StatelessWidget {
  const _LogBrickAction({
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
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: completed ? '$title placed today' : 'Place $title',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compactHeight = constraints.maxHeight < 116;
              final iconSize = compactHeight ? 42.0 : 46.0;
              final iconGlyphSize = compactHeight ? 22.0 : 24.0;
              return Container(
                padding: EdgeInsets.fromLTRB(
                  8,
                  compactHeight ? 8 : 9,
                  8,
                  compactHeight ? 7 : 8,
                ),
                decoration: BoxDecoration(
                  color: BrickColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: completed
                        ? color.withValues(alpha: .45)
                        : BrickColors.border,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .12),
                      blurRadius: 22,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    BrickIconTile(
                      icon: icon,
                      color: color,
                      size: iconSize,
                      iconSize: iconGlyphSize,
                      filled: completed,
                      showCheckBadge: completed,
                    ),
                    SizedBox(height: compactHeight ? 5 : 6),
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: BrickColors.charcoal,
                              fontWeight: FontWeight.w700,
                              height: 1.05,
                            ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MenuAnchorButton extends StatelessWidget {
  const _MenuAnchorButton();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          color: BrickColors.sage,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: BrickColors.sage.withValues(alpha: .34),
              blurRadius: 22,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: const Icon(
          Icons.check_rounded,
          color: BrickColors.surface,
          size: 38,
        ),
      ),
    );
  }
}

class _EmptyLogMessage extends StatelessWidget {
  const _EmptyLogMessage();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 24,
      right: 24,
      bottom: 110,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: BrickColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: BrickColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .1),
              blurRadius: 20,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Text(
          'Create a brick before placing one.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }
}
