import 'package:flutter/material.dart';

import '../../models/habit.dart';
import '../../models/widget_config.dart';
import '../../services/brick_widget_service.dart';
import '../../services/habit_progress_service.dart';
import '../../services/habit_visuals.dart';
import '../../shared/widgets/brand.dart';
import '../../shared/widgets/brick_components.dart';
import '../../shared/widgets/progress_components.dart';
import '../../state/brick_scope.dart';
import '../../state/brick_state.dart';
import '../../theme/brick_theme.dart';

class AddWidgetScreen extends StatefulWidget {
  const AddWidgetScreen({super.key});

  static const routeName = '/add-widget';

  @override
  State<AddWidgetScreen> createState() => _AddWidgetScreenState();
}

class _AddWidgetScreenState extends State<AddWidgetScreen> {
  String? _selectedHabitId;
  var _type = WidgetType.singleBrick;
  var _size = WidgetSize.medium;
  var _didHydrateRoute = false;
  var _didApplySavedConfig = false;
  var _saving = false;

  static const _singleBrickSizes = [WidgetSize.small, WidgetSize.medium];
  static const _brickListSizes = [WidgetSize.medium, WidgetSize.large];

  List<WidgetSize> get _availableSizes {
    return _type == WidgetType.singleBrick
        ? _singleBrickSizes
        : _brickListSizes;
  }

  void _coerceSizeForType() {
    if (_availableSizes.contains(_size)) return;
    _size = WidgetSize.medium;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didHydrateRoute) return;
    final argument = ModalRoute.of(context)?.settings.arguments;
    if (argument is String) {
      _selectedHabitId = argument;
      _type = WidgetType.singleBrick;
      _size = WidgetSize.medium;
      _didApplySavedConfig = true;
    }
    _didHydrateRoute = true;
  }

  Future<void> _save() async {
    if (_saving) return;
    _coerceSizeForType();
    final habitId = _type == WidgetType.brickList
        ? 'brick_list'
        : _selectedHabitId;
    if (habitId == null) return;

    setState(() => _saving = true);
    final state = BrickScope.read(context);
    WidgetPinRequestResult pinResult;
    try {
      await state.saveWidgetConfig(
        habitId: habitId,
        size: _size,
        tapToComplete: true,
        type: _type,
      );
      pinResult = await state.requestNativeWidgetPin(size: _size);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(_pinResultMessage(pinResult))));
  }

  String _pinResultMessage(WidgetPinRequestResult result) {
    return switch (result) {
      WidgetPinRequestResult.added => 'Widget added to your home screen.',
      WidgetPinRequestResult.denied =>
        'Widget was not added. Tap Add Widget again and approve the phone request.',
      WidgetPinRequestResult.unsupported =>
        'Widget saved. Add Brick manually from your phone widget list.',
      WidgetPinRequestResult.unavailable =>
        'Widget saved, but Brick could not confirm it was added.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = BrickScope.watch(context);

    if (!state.isLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final habits = state.activeHabits;
    if (_selectedHabitId == null && habits.isNotEmpty) {
      _selectedHabitId = habits.first.id;
    }
    WidgetConfig? savedConfig;
    for (final config in state.widgetConfigs) {
      if (config.size == _size) {
        savedConfig = config;
        break;
      }
    }
    if (!_didApplySavedConfig && savedConfig != null) {
      _type = savedConfig.type;
      if (savedConfig.type == WidgetType.singleBrick) {
        _selectedHabitId = savedConfig.habitId;
      }
      _size = savedConfig.size;
      _didApplySavedConfig = true;
    }
    final fallbackHabit = habits.isEmpty ? null : habits.first;
    final habit = state.habitById(_selectedHabitId) ?? fallbackHabit;
    final stats = habit == null ? null : state.statsFor(habit);
    final dueHabits = state.dueHabitsToday;
    _coerceSizeForType();
    final sizeOptions = _availableSizes;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 30),
          children: [
            Row(
              children: [
                AppIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Add Widget',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Choose a brick and a size.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 34),
            if (habits.isEmpty)
              BrickCard(
                child: Text(
                  'Create an active brick before setting up a widget.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              )
            else ...[
              SectionLabel('Preview - ${_sizeLabel(_size)}'),
              WidgetPreviewFrame(
                label: _sizeDescription(_size),
                child: _type == WidgetType.brickList
                    ? _selectedListPreview(dueHabits, state)
                    : _selectedPreview(habit!, stats!),
              ),
              const SizedBox(height: 34),
              BrickCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Widget Type',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 14),
                          SegmentedChoice(
                            selectedIndex: WidgetType.values.indexOf(_type),
                            onChanged: (index) {
                              setState(() {
                                _type = WidgetType.values[index];
                                _coerceSizeForType();
                              });
                            },
                            options: const [
                              SegmentOption(label: 'Single Brick'),
                              SegmentOption(label: 'Brick List'),
                            ],
                          ),
                          if (_type == WidgetType.brickList) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Shows bricks due today with quick place actions.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (_type == WidgetType.singleBrick) ...[
                      const Divider(indent: 20, endIndent: 20),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                        child: DropdownButtonFormField<String>(
                          key: ValueKey(_selectedHabitId),
                          initialValue: _selectedHabitId,
                          decoration: const InputDecoration(
                            labelText: 'Brick',
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            for (final option in habits)
                              DropdownMenuItem(
                                value: option.id,
                                child: Text(option.title),
                              ),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _selectedHabitId = value;
                            });
                          },
                        ),
                      ),
                    ],
                    const Divider(indent: 20, endIndent: 20),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Widget Size',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 14),
                          SegmentedChoice(
                            selectedIndex: sizeOptions.indexOf(_size),
                            onChanged: (index) {
                              setState(() {
                                _size = sizeOptions[index];
                              });
                            },
                            options: [
                              for (final size in sizeOptions)
                                SegmentOption(label: _sizeLabel(size)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (savedConfig != null) ...[
                const SizedBox(height: 18),
                BrickCard(
                  child: Text(
                    savedConfig.type == WidgetType.brickList
                        ? 'Saved: ${_sizeLabel(savedConfig.size)} Brick List widget.'
                        : 'Saved: ${_sizeLabel(savedConfig.size)} Single Brick widget.',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              PrimaryBrickButton(
                label: _saving ? 'Waiting for phone...' : 'Add Widget',
                color: BrickColors.softBlue,
                onPressed: _save,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _selectedPreview(Habit habit, HabitStats stats) {
    final color = HabitVisuals.colorForKey(habit.colorKey);
    switch (_size) {
      case WidgetSize.small:
        return SmallWidgetShell(
          child: _WidgetPreviewSmall(
            icon: HabitVisuals.iconForKey(habit.iconKey),
            color: color,
            title: habit.title,
            streak: stats.currentStreak,
            completedToday: stats.completedToday,
          ),
        );
      case WidgetSize.medium:
        return MediumWidgetShell(
          child: _WidgetPreviewMedium(
            icon: HabitVisuals.iconForKey(habit.iconKey),
            color: color,
            title: habit.title,
            streak: stats.currentStreak,
            completedToday: stats.completedToday,
            weekCompletion: stats.weekCompletion,
          ),
        );
      case WidgetSize.large:
        return MediumWidgetShell(
          child: _WidgetPreviewMedium(
            icon: HabitVisuals.iconForKey(habit.iconKey),
            color: color,
            title: habit.title,
            streak: stats.currentStreak,
            completedToday: stats.completedToday,
            weekCompletion: stats.weekCompletion,
          ),
        );
    }
  }

  Widget _selectedListPreview(List<Habit> dueHabits, BrickState state) {
    final listLimit = switch (_size) {
      WidgetSize.small => 3,
      WidgetSize.medium => 3,
      WidgetSize.large => 4,
    };
    final previewHabits = (dueHabits.isEmpty ? state.activeHabits : dueHabits)
        .take(listLimit)
        .toList();
    final completedIds = {
      for (final habit in previewHabits)
        if (state.isCompletedToday(habit.id)) habit.id,
    };
    final child = _WidgetPreviewList(
      habits: previewHabits,
      completedIds: completedIds,
      showOpenButton: true,
      large: _size == WidgetSize.large,
      emptyText: dueHabits.isEmpty ? 'No bricks due today' : null,
    );
    switch (_size) {
      case WidgetSize.small:
        return MediumWidgetShell(child: child);
      case WidgetSize.medium:
        return MediumWidgetShell(child: child);
      case WidgetSize.large:
        return LargeWidgetShell(child: child);
    }
  }
}

class _WidgetPreviewList extends StatelessWidget {
  const _WidgetPreviewList({
    required this.habits,
    required this.completedIds,
    required this.showOpenButton,
    required this.large,
    this.emptyText,
  });

  final List<Habit> habits;
  final Set<String> completedIds;
  final bool showOpenButton;
  final bool large;
  final String? emptyText;

  @override
  Widget build(BuildContext context) {
    return BrickCard(
      padding: EdgeInsets.all(large ? 18 : 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Today',
                  style: large
                      ? Theme.of(context).textTheme.headlineMedium
                      : Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (showOpenButton) const _WidgetPreviewOpenButton(),
            ],
          ),
          if (large) ...[
            const SizedBox(height: 4),
            Text(
              'Place bricks due today',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: BrickColors.muted),
            ),
          ],
          const SizedBox(height: 12),
          if (emptyText != null)
            Text(
              emptyText!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else
            for (final habit in habits) ...[
              _WidgetPreviewListRow(
                habit: habit,
                completed: completedIds.contains(habit.id),
                large: large,
              ),
              if (habit != habits.last) SizedBox(height: large ? 10 : 8),
            ],
        ],
      ),
    );
  }
}

class _WidgetPreviewListRow extends StatelessWidget {
  const _WidgetPreviewListRow({
    required this.habit,
    required this.completed,
    required this.large,
  });

  final Habit habit;
  final bool completed;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final color = HabitVisuals.colorForKey(habit.colorKey);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: large ? 44 : 32),
      child: Row(
        children: [
          CompletionDot(
            completed: completed,
            color: color,
            size: large ? 22 : 18,
          ),
          SizedBox(width: large ? 10 : 8),
          Icon(
            HabitVisuals.iconForKey(habit.iconKey),
            size: large ? 22 : 18,
            color: color,
          ),
          SizedBox(width: large ? 10 : 8),
          Expanded(
            child: Text(
              habit.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: large
                  ? Theme.of(context).textTheme.titleMedium
                  : Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _WidgetPreviewSmall extends StatelessWidget {
  const _WidgetPreviewSmall({
    required this.icon,
    required this.color,
    required this.title,
    required this.streak,
    required this.completedToday,
  });

  final IconData icon;
  final Color color;
  final String title;
  final int streak;
  final bool completedToday;

  @override
  Widget build(BuildContext context) {
    return BrickCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          BrickIconTile(
            icon: icon,
            color: color,
            size: 44,
            iconSize: 24,
            filled: completedToday,
            showCheckBadge: completedToday,
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CompletionDot(completed: completedToday, color: color, size: 18),
              const SizedBox(width: 6),
              Text('$streak', style: Theme.of(context).textTheme.labelLarge),
            ],
          ),
        ],
      ),
    );
  }
}

class _WidgetPreviewMedium extends StatelessWidget {
  const _WidgetPreviewMedium({
    required this.icon,
    required this.color,
    required this.title,
    required this.streak,
    required this.completedToday,
    required this.weekCompletion,
  });

  final IconData icon;
  final Color color;
  final String title;
  final int streak;
  final bool completedToday;
  final List<bool> weekCompletion;

  @override
  Widget build(BuildContext context) {
    return BrickCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BrickIconTile(
                icon: icon,
                color: color,
                size: 48,
                iconSize: 25,
                filled: completedToday,
                showCheckBadge: completedToday,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const _WidgetPreviewOpenButton(),
            ],
          ),
          const SizedBox(height: 12),
          WeeklyProgressStrip(
            completed: weekCompletion,
            color: color,
            compact: true,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '$streak',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(width: 6),
              Text('day streak', style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ],
      ),
    );
  }
}

class _WidgetPreviewOpenButton extends StatelessWidget {
  const _WidgetPreviewOpenButton();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: BrickColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BrickColors.border),
      ),
      child: const BrickLogo(size: 22),
    );
  }
}

String _sizeLabel(WidgetSize size) {
  switch (size) {
    case WidgetSize.small:
      return 'Small';
    case WidgetSize.medium:
      return 'Medium';
    case WidgetSize.large:
      return 'Large';
  }
}

String _sizeDescription(WidgetSize size) {
  switch (size) {
    case WidgetSize.small:
      return 'Small - 2 x 2';
    case WidgetSize.medium:
      return 'Medium - 4 x 2';
    case WidgetSize.large:
      return 'Large - 4 x 4';
  }
}
