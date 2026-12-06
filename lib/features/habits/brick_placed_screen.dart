import 'dart:ui' as ui;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/habit.dart';
import '../../services/brick_milestones.dart';
import '../../services/habit_progress_service.dart';
import '../../shared/widgets/brand.dart';
import '../../shared/widgets/brick_components.dart';
import '../../state/brick_scope.dart';
import '../../theme/brick_theme.dart';
import 'home_screen.dart';

class BrickPlacedScreen extends StatefulWidget {
  const BrickPlacedScreen({super.key});

  static const routeName = '/brick-placed';

  @override
  State<BrickPlacedScreen> createState() => _BrickPlacedScreenState();
}

class _BrickPlacedScreenState extends State<BrickPlacedScreen> {
  Future<void> _shareProgress({
    required Habit habit,
    required BrickMilestonePresentation presentation,
    required int totalPlaced,
  }) async {
    final frequencyLine = _shareFrequencyLine(habit);
    final progressLine = _maintenanceLine(totalPlaced);
    final fallbackText =
        'Brick placed.\n\n${habit.title}\n$frequencyLine\n$progressLine\n\nBuilt with Brick.';
    try {
      await _precacheShareAssets(presentation);
      final bytes = await _renderShareCard(
        habit: habit,
        presentation: presentation,
        totalPlaced: totalPlaced,
      );
      if (bytes == null) {
        await _shareText(fallbackText);
        return;
      }
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          title: 'Brick placed',
          text: fallbackText,
          files: [
            XFile.fromData(
              bytes,
              mimeType: 'image/png',
              name: 'brick-progress.png',
            ),
          ],
          fileNameOverrides: const ['brick-progress.png'],
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      await _shareText(fallbackText);
    }
  }

  Future<void> _precacheShareAssets(
    BrickMilestonePresentation presentation,
  ) async {
    await Future.wait([
      precacheImage(AssetImage(presentation.imageAsset), context),
      precacheImage(const AssetImage('lib/other/logo_mark.png'), context),
      precacheImage(const AssetImage('lib/other/appstore.png'), context),
      precacheImage(const AssetImage('lib/other/googleplay.png'), context),
    ]);
  }

  Future<Uint8List?> _renderShareCard({
    required Habit habit,
    required BrickMilestonePresentation presentation,
    required int totalPlaced,
  }) async {
    final key = GlobalKey();
    final overlay = Overlay.of(context);
    final entry = OverlayEntry(
      builder: (overlayContext) {
        return Positioned.fill(
          child: IgnorePointer(
            child: Align(
              alignment: Alignment.topCenter,
              child: Opacity(
                opacity: .01,
                child: SizedBox(
                  width: 360,
                  height: 640,
                  child: RepaintBoundary(
                    key: key,
                    child: MediaQuery.withNoTextScaling(
                      child: _MilestoneShareCard(
                        habit: habit,
                        presentation: presentation,
                        totalPlaced: totalPlaced,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    overlay.insert(entry);
    try {
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 80));
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      final image = await boundary?.toImage(pixelRatio: 3);
      final byteData = await image?.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } finally {
      entry.remove();
    }
  }

  Future<void> _shareText(String text) async {
    if (!mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        title: 'Brick placed',
        text: text,
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = BrickScope.watch(context);
    final argument = ModalRoute.of(context)?.settings.arguments;
    final habit = state.habitById(argument is String ? argument : null);

    if (!state.isLoaded || habit == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final stats = state.statsFor(habit);
    final target = HabitProgressService.foundationTargetFor(stats.totalPlaced);
    final progress = HabitProgressService.foundationProgressTowardTarget(stats);
    final remaining = HabitProgressService.foundationRemainingTowardTarget(
      stats,
    );
    final presentation = BrickMilestones.presentationFor(
      count: stats.totalPlaced,
      voice: state.builderVoice,
    );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: _MilestoneArtworkCard(
                  habit: habit,
                  presentation: presentation,
                  progress: progress,
                  remaining: remaining,
                  target: target,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlineBrickButton(
                        label: 'Share',
                        icon: Icons.ios_share_rounded,
                        onPressed: () => _shareProgress(
                          habit: habit,
                          presentation: presentation,
                          totalPlaced: stats.totalPlaced,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PrimaryBrickButton(
                        label: 'Keep building',
                        onPressed: () {
                          Navigator.of(context).pushNamedAndRemoveUntil(
                            HomeScreen.routeName,
                            (route) => false,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MilestoneArtworkCard extends StatelessWidget {
  const _MilestoneArtworkCard({
    required this.habit,
    required this.presentation,
    required this.progress,
    required this.remaining,
    required this.target,
  });

  final Habit habit;
  final BrickMilestonePresentation presentation;
  final int progress;
  final int remaining;
  final int target;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      key: const ValueKey('milestone-artwork-card'),
      aspectRatio: .635,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFF7F5F1),
            border: Border.all(color: BrickColors.border),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final height = constraints.maxHeight;
              final titleSize = (width * .115).clamp(36.0, 48.0);
              final habitSize = _habitTitleSize(habit.title, width);
              return Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    presentation.imageAsset,
                    key: const ValueKey('milestone-artwork-image'),
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    filterQuality: FilterQuality.high,
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: height * .47,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFFF7F5F1),
                            Color(0xF2F7F5F1),
                            Color(0xA8F7F5F1),
                            Color(0x00F7F5F1),
                          ],
                          stops: [0, .42, .74, 1],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: height * .25,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x00F7F5F1),
                            Color(0xB8F7F5F1),
                            Color(0xFFF7F5F1),
                          ],
                          stops: [0, .56, 1],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: width * .11,
                    left: 22,
                    right: 22,
                    child: Column(
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Brick placed',
                            maxLines: 1,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.displayLarge
                                ?.copyWith(
                                  fontFamily: 'serif',
                                  fontSize: titleSize,
                                  height: 1,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF17312F),
                                ),
                          ),
                        ),
                        SizedBox(height: width * .045),
                        const _MilestoneDivider(),
                        SizedBox(height: width * .04),
                        Text(
                          habit.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                fontFamily: 'serif',
                                fontSize: habitSize,
                                height: 1.05,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF17312F),
                              ),
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '$progress / $target ${progress == 1 ? 'brick' : 'bricks'} placed',
                            maxLines: 1,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: BrickColors.sage,
                                  fontSize: (width * .045).clamp(15.0, 19.0),
                                  height: 1.1,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 22,
                    right: 22,
                    bottom: width * .07,
                    child: _MilestoneRemaining(
                      remaining: remaining,
                      target: target,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  double _habitTitleSize(String value, double width) {
    if (value.length <= 18) return (width * .064).clamp(21.0, 27.0);
    if (value.length <= 24) return (width * .056).clamp(19.0, 24.0);
    return (width * .05).clamp(17.0, 21.0);
  }
}

class _MilestoneDivider extends StatelessWidget {
  const _MilestoneDivider();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 112,
      height: 14,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(height: 1, color: BrickColors.sage.withValues(alpha: .55)),
          Transform.rotate(
            angle: .785,
            child: Container(width: 10, height: 10, color: BrickColors.sage),
          ),
        ],
      ),
    );
  }
}

class _MilestoneRemaining extends StatelessWidget {
  const _MilestoneRemaining({required this.remaining, required this.target});

  final int remaining;
  final int target;

  @override
  Widget build(BuildContext context) {
    final label = target == 66
        ? '$remaining to Foundation'
        : '$remaining to $target';
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            color: const Color(0xFF17312F).withValues(alpha: .55),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontFamily: 'serif',
                fontSize: 21,
                height: 1,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF17312F),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 1,
            color: const Color(0xFF17312F).withValues(alpha: .55),
          ),
        ),
      ],
    );
  }
}

class _MilestoneShareCard extends StatelessWidget {
  const _MilestoneShareCard({
    required this.habit,
    required this.presentation,
    required this.totalPlaced,
  });

  final Habit habit;
  final BrickMilestonePresentation presentation;
  final int totalPlaced;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(color: Color(0xFFF7F5F1)),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            presentation.imageAsset,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            filterQuality: FilterQuality.high,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFFF7F5F1).withValues(alpha: .34),
                  const Color(0xFFF7F5F1).withValues(alpha: .12),
                  const Color(0xFFF7F5F1).withValues(alpha: 0),
                  const Color(0xFFF7F5F1).withValues(alpha: .10),
                  const Color(0xFFF7F5F1).withValues(alpha: .88),
                ],
                stops: const [0, .26, .56, .78, 1],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 76, 28, 24),
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Brick placed',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontSize: 36,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF17312F),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const _ShareDivider(),
                const SizedBox(height: 22),
                Text(
                  habit.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontSize: 22,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF263334),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _shareFrequencyLine(habit),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: const Color(0xFF263334),
                    fontSize: 16,
                    height: 1.15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _maintenanceLine(totalPlaced),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: const Color(0xFF263334),
                    fontSize: 14,
                    height: 1.2,
                  ),
                ),
                const Spacer(),
                const _ShareBrandLockup(),
                const SizedBox(height: 14),
                const _StoreBadges(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _shareFrequencyLine(Habit habit) {
  switch (habit.frequency) {
    case HabitFrequency.daily:
      return 'Every day';
    case HabitFrequency.weekdays:
      return 'Every weekday';
    case HabitFrequency.weekly:
      return 'Weekly';
    case HabitFrequency.custom:
      final days = habit.selectedWeekdays.toSet().length;
      if (days == 7) return 'Every day';
      if (days == 5 &&
          habit.selectedWeekdays.toSet().containsAll(const [1, 2, 3, 4, 5])) {
        return 'Every weekday';
      }
      if (days <= 1) return 'Weekly';
      return '$days times a week';
  }
}

String _maintenanceLine(int totalPlaced) {
  final unit = totalPlaced == 1 ? 'day' : 'days';
  return '$totalPlaced $unit of maintaining this habit!';
}

class _ShareDivider extends StatelessWidget {
  const _ShareDivider();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      height: 14,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(height: 1, color: BrickColors.sage.withValues(alpha: .72)),
          Transform.rotate(
            angle: .785,
            child: Container(width: 11, height: 11, color: BrickColors.sage),
          ),
        ],
      ),
    );
  }
}

class _ShareBrandLockup extends StatelessWidget {
  const _ShareBrandLockup();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            text: 'Built with ',
            children: const [
              TextSpan(
                text: 'Brick.',
                style: TextStyle(color: BrickColors.sage),
              ),
            ],
          ),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: const Color(0xFF263334),
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 5),
        const BrickLogo(size: 28),
      ],
    );
  }
}

class _StoreBadges extends StatelessWidget {
  const _StoreBadges();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 34,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _StoreBadgeImage(
            asset: 'lib/other/appstore.png',
            semanticLabel: 'Download on the App Store',
            width: 102,
          ),
          SizedBox(width: 10),
          _StoreBadgeImage(
            asset: 'lib/other/googleplay.png',
            semanticLabel: 'Get it on Google Play',
            width: 112,
          ),
        ],
      ),
    );
  }
}

class _StoreBadgeImage extends StatelessWidget {
  const _StoreBadgeImage({
    required this.asset,
    required this.semanticLabel,
    required this.width,
  });

  final String asset;
  final String semanticLabel;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      image: true,
      child: SizedBox(
        width: width,
        height: 34,
        child: Image.asset(
          asset,
          fit: BoxFit.contain,
          alignment: Alignment.center,
          filterQuality: FilterQuality.high,
          gaplessPlayback: true,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
