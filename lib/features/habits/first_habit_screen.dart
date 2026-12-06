import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/habit.dart';
import '../../services/habit_visuals.dart';
import '../../shared/widgets/brand.dart';
import '../../shared/widgets/brick_components.dart';
import '../../state/brick_scope.dart';
import '../../state/brick_state.dart';
import '../../theme/brick_theme.dart';
import 'home_screen.dart';

class FirstHabitScreen extends StatefulWidget {
  const FirstHabitScreen({super.key});

  static const routeName = '/first-habit';

  @override
  State<FirstHabitScreen> createState() => _FirstHabitScreenState();
}

class _FirstHabitScreenState extends State<FirstHabitScreen> {
  final _actionController = TextEditingController();
  final _identityController = TextEditingController();
  final _scrollController = ScrollController();
  var _frequency = HabitFrequency.daily;
  var _weeklyDueWeekday = DateTime.monday;
  var _reminderEnabled = true;
  var _reminderTime = const TimeOfDay(hour: 8, minute: 0);
  var _customWeekdays = <int>[];
  var _reminderTimes = <TimeOfDay>[const TimeOfDay(hour: 8, minute: 0)];
  var _selectedIconKey = HabitVisuals.iconKeyForAction('');
  var _selectedColorKey = 'sage';
  var _iconManuallySelected = false;
  var _didHydrate = false;
  String? _editingHabitId;

  @override
  void initState() {
    super.initState();
    _actionController.addListener(_syncSuggestedVisuals);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didHydrate) return;

    final state = BrickScope.watch(context);
    if (!state.isLoaded) return;

    final argument = ModalRoute.of(context)?.settings.arguments;
    _editingHabitId = argument is String ? argument : null;
    final habit = state.habitById(_editingHabitId);
    if (_editingHabitId != null && habit != null) {
      _selectedIconKey = habit.iconKey;
      _selectedColorKey = habit.colorKey;
      _iconManuallySelected = true;
      _actionController.text = habit.actionText;
      _identityController.text = habit.identityText;
      _frequency = habit.frequency;
      _weeklyDueWeekday = habit.weeklyDueWeekday;
      _customWeekdays = [...habit.selectedWeekdays];
      _reminderEnabled = habit.reminderEnabled || habit.smartReminderEnabled;
      _reminderTimes = habit.reminderTimes.isEmpty
          ? [habit.reminderTime]
          : [...habit.reminderTimes];
      _reminderTime = _reminderTimes.first;
    } else {
      _weeklyDueWeekday = state.today.weekday;
      _customWeekdays = [state.today.weekday];
      final availableColors = state.availableHabitColorKeys(
        excludingHabitId: _editingHabitId,
      );
      _selectedColorKey = availableColors.isEmpty
          ? HabitVisuals.habitColorKeys.first
          : availableColors.first;
      _syncSuggestedVisuals();
    }

    _didHydrate = true;
  }

  @override
  void dispose() {
    _actionController.removeListener(_syncSuggestedVisuals);
    _actionController.dispose();
    _identityController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _syncSuggestedVisuals() {
    final suggested = HabitVisuals.iconKeyForAction(_actionController.text);
    final shouldUpdateIcon =
        !_iconManuallySelected && suggested != _selectedIconKey;
    if (!shouldUpdateIcon) return;
    setState(() {
      _selectedIconKey = suggested;
    });
  }

  Future<TimeOfDay?> _pickTime(TimeOfDay initialTime) {
    FocusManager.instance.primaryFocus?.unfocus();
    return showModalBottomSheet<TimeOfDay>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: BrickColors.surface,
      builder: (sheetContext) {
        return _ReminderTimePickerSheet(initialTime: initialTime);
      },
    );
  }

  Future<void> _addReminderTime() async {
    final scrollOffset = _captureScrollOffset();
    final picked = await _pickTime(
      _reminderTimes.isEmpty ? _reminderTime : _reminderTimes.last,
    );
    if (picked == null) return;
    setState(() {
      _reminderTimes = _normalizedTimes([..._reminderTimes, picked]);
      _reminderTime = _reminderTimes.first;
    });
    _restoreScrollOffset(scrollOffset);
  }

  Future<void> _editReminderTime(TimeOfDay time) async {
    final scrollOffset = _captureScrollOffset();
    final picked = await _pickTime(time);
    if (picked == null) return;
    setState(() {
      _reminderTimes = _normalizedTimes([
        for (final item in _reminderTimes)
          _sameTime(item, time) ? picked : item,
      ]);
      _reminderTime = _reminderTimes.first;
    });
    _restoreScrollOffset(scrollOffset);
  }

  void _removeReminderTime(TimeOfDay time) {
    if (_reminderTimes.length == 1) return;
    setState(() {
      _reminderTimes = [
        for (final item in _reminderTimes)
          if (!_sameTime(item, time)) item,
      ];
      _reminderTime = _reminderTimes.first;
    });
  }

  Future<void> _save() async {
    final actionText = _actionController.text.trim();
    final identityText = _identityController.text.trim();
    final selectedWeekdays = _selectedWeekdaysForSave();
    final reminderTimes = _reminderTimesForSave();
    if (actionText.isEmpty || identityText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add what you are becoming and the brick.'),
        ),
      );
      return;
    }
    if (_frequency == HabitFrequency.custom && selectedWeekdays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose at least one custom day.')),
      );
      return;
    }

    final state = BrickScope.read(context);
    if (_reminderEnabled) {
      await _maybeEnableReminders(state);
    }
    if (!mounted) return;
    if (_editingHabitId == null) {
      try {
        await state.createHabit(
          actionText: actionText,
          identityText: identityText,
          frequency: _frequency,
          weeklyDueWeekday: _weeklyDueWeekday,
          reminderEnabled: _reminderEnabled,
          reminderTime: reminderTimes.first,
          smartReminderEnabled: _reminderEnabled,
          selectedWeekdays: selectedWeekdays,
          reminderTimes: reminderTimes,
          iconKey: _selectedIconKey,
          colorKey: _selectedColorKey,
        );
      } on BrickLimitReachedException {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'You can keep 6 bricks alive. Archive one to create another.',
            ),
          ),
        );
        return;
      }
      if (!mounted) return;
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(HomeScreen.routeName, (route) => false);
      return;
    }

    await state.updateHabit(
      _editingHabitId!,
      actionText: actionText,
      identityText: identityText,
      frequency: _frequency,
      weeklyDueWeekday: _weeklyDueWeekday,
      reminderEnabled: _reminderEnabled,
      reminderTime: reminderTimes.first,
      smartReminderEnabled: _reminderEnabled,
      selectedWeekdays: selectedWeekdays,
      reminderTimes: reminderTimes,
      iconKey: _selectedIconKey,
      colorKey: _selectedColorKey,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Brick saved.')));
    Navigator.of(context).maybePop();
  }

  Future<void> _maybeEnableReminders(BrickState state) async {
    if (state.appSettings.notificationsEnabled) return;
    final wantsReminders = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Allow brick reminders?'),
          content: const Text(
            'Brick can remind you at the time you choose. This uses local notifications on this phone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Allow'),
            ),
          ],
        );
      },
    );
    if (wantsReminders != true || !mounted) return;
    final granted = await state.requestNotificationPermission();
    if (!mounted) return;
    if (granted) {
      await state.updateNotificationsEnabled(true);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Notification permission was not granted.')),
    );
  }

  List<int> _selectedWeekdaysForSave() {
    switch (_frequency) {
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
        return [_weeklyDueWeekday];
      case HabitFrequency.custom:
        return [..._customWeekdays]..sort();
    }
  }

  List<TimeOfDay> _reminderTimesForSave() {
    return _normalizedTimes(
      _reminderTimes.isEmpty ? [_reminderTime] : _reminderTimes,
    );
  }

  List<TimeOfDay> _normalizedTimes(List<TimeOfDay> times) {
    final seen = <String>{};
    final result = <TimeOfDay>[];
    for (final time in times) {
      final key = _timeKey(time);
      if (seen.add(key)) result.add(time);
    }
    result.sort((a, b) {
      final hour = a.hour.compareTo(b.hour);
      return hour == 0 ? a.minute.compareTo(b.minute) : hour;
    });
    return result;
  }

  bool _sameTime(TimeOfDay a, TimeOfDay b) => _timeKey(a) == _timeKey(b);

  String _timeKey(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  double? _captureScrollOffset() {
    if (!_scrollController.hasClients) return null;
    return _scrollController.offset;
  }

  void _restoreScrollOffset(double? offset) {
    if (offset == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final max = _scrollController.position.maxScrollExtent;
      _scrollController.jumpTo(offset.clamp(0.0, max).toDouble());
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = BrickScope.watch(context);
    final isEditing = _editingHabitId != null;
    final isFirstBrick = !isEditing && !state.hasActiveHabits;

    if (!state.isLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 30),
          children: [
            const Center(child: BrickLockup(centered: true, logoSize: 38)),
            const SizedBox(height: 34),
            Center(
              child: InfoPill(
                label: isEditing
                    ? 'Edit Brick'
                    : isFirstBrick
                    ? 'Your First Brick'
                    : 'New Brick',
                icon: isEditing ? Icons.edit_outlined : Icons.looks_one_rounded,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isEditing
                  ? 'Edit Brick'
                  : isFirstBrick
                  ? 'Create one brick.'
                  : 'Create one brick.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 14),
            Text(
              'One brick today. Keep the thread.',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: BrickColors.muted),
            ),
            const SizedBox(height: 36),
            BrickCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What are you becoming?',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  _PromptField(
                    controller: _identityController,
                    hintText: 'A writer (the improvement you want to embody)',
                  ),
                  const SizedBox(height: 12),
                  _SuggestionChips(
                    suggestions: const [
                      'A writer',
                      'A lifter',
                      'A saxophone player',
                      'Calmer',
                      'More disciplined',
                      'A better sleeper',
                      'Stronger',
                    ],
                    onSelected: (value) => _identityController.text = value,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'What brick will you place?',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  _PromptField(
                    controller: _actionController,
                    hintText:
                        'Write (the activity you will do to become better)',
                  ),
                  const SizedBox(height: 12),
                  _SuggestionChips(
                    suggestions: const [
                      'Lift',
                      'Write',
                      'Practice saxophone',
                      'Read 20 pages',
                      'Walk 30 minutes',
                      'Sleep before 23:00',
                    ],
                    onSelected: (value) => _actionController.text = value,
                  ),
                  const SizedBox(height: 20),
                  _VisualChoicePanel(
                    selectedIconKey: _selectedIconKey,
                    selectedColorKey: _selectedColorKey,
                    suggestedIconKey: HabitVisuals.iconKeyForAction(
                      _actionController.text,
                    ),
                    availableColorKeys: state.availableHabitColorKeys(
                      excludingHabitId: _editingHabitId,
                    ),
                    onIconSelected: (iconKey) {
                      setState(() {
                        _selectedIconKey = iconKey;
                        _iconManuallySelected = true;
                      });
                    },
                    onColorSelected: (colorKey) {
                      setState(() {
                        _selectedColorKey = colorKey;
                      });
                    },
                    onUseSuggestion: () {
                      setState(() {
                        _selectedIconKey = HabitVisuals.iconKeyForAction(
                          _actionController.text,
                        );
                        _iconManuallySelected = false;
                      });
                    },
                  ),
                  const SizedBox(height: 24),
                  Text('When?', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  SegmentedChoice(
                    selectedIndex: [
                      HabitFrequency.daily,
                      HabitFrequency.weekdays,
                      HabitFrequency.weekly,
                    ].indexOf(_frequency),
                    onChanged: (index) {
                      final frequency = [
                        HabitFrequency.daily,
                        HabitFrequency.weekdays,
                        HabitFrequency.weekly,
                      ][index];
                      setState(() => _frequency = frequency);
                    },
                    options: const [
                      SegmentOption(label: 'Daily'),
                      SegmentOption(label: 'Weekdays'),
                      SegmentOption(label: 'Weekly'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ChoiceChip(
                      selected: _frequency == HabitFrequency.custom,
                      label: const Text('Custom days'),
                      showCheckmark: false,
                      selectedColor: BrickColors.sage,
                      backgroundColor: BrickColors.surface,
                      labelStyle: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(
                            color: _frequency == HabitFrequency.custom
                                ? BrickColors.surface
                                : BrickColors.muted,
                            fontWeight: FontWeight.w500,
                          ),
                      side: BorderSide(
                        color: _frequency == HabitFrequency.custom
                            ? BrickColors.sage
                            : BrickColors.border,
                      ),
                      onSelected: (_) {
                        setState(() => _frequency = HabitFrequency.custom);
                      },
                    ),
                  ),
                  if (_frequency == HabitFrequency.weekly) ...[
                    const SizedBox(height: 14),
                    DropdownButtonFormField<int>(
                      initialValue: _weeklyDueWeekday,
                      decoration: const InputDecoration(
                        labelText: 'Due day',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: DateTime.monday,
                          child: Text('Monday'),
                        ),
                        DropdownMenuItem(
                          value: DateTime.tuesday,
                          child: Text('Tuesday'),
                        ),
                        DropdownMenuItem(
                          value: DateTime.wednesday,
                          child: Text('Wednesday'),
                        ),
                        DropdownMenuItem(
                          value: DateTime.thursday,
                          child: Text('Thursday'),
                        ),
                        DropdownMenuItem(
                          value: DateTime.friday,
                          child: Text('Friday'),
                        ),
                        DropdownMenuItem(
                          value: DateTime.saturday,
                          child: Text('Saturday'),
                        ),
                        DropdownMenuItem(
                          value: DateTime.sunday,
                          child: Text('Sunday'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _weeklyDueWeekday = value);
                      },
                    ),
                  ],
                  if (_frequency == HabitFrequency.custom) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Custom days',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    _WeekdayChipPicker(
                      selectedWeekdays: _customWeekdays,
                      onChanged: (days) {
                        setState(() => _customWeekdays = days);
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 30),
            if (!isEditing && !state.canCreateBrick) ...[
              BrickCard(
                child: Text(
                  'You have 6 bricks alive. Archive one before creating another.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              const SizedBox(height: 22),
            ],
            const SectionLabel('Reminder'),
            BrickCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: BrickColors.softSage,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.notifications_none_rounded,
                          color: BrickColors.sage,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Use reminders',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _reminderEnabled
                                  ? 'Notify me on due days.'
                                  : 'No notifications for this brick.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      BrickSwitch(
                        value: _reminderEnabled,
                        onChanged: (value) {
                          setState(() => _reminderEnabled = value);
                        },
                      ),
                    ],
                  ),
                  if (_reminderEnabled) ...[
                    const SizedBox(height: 18),
                    Text(
                      'Reminder times',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Brick will notify you on due days. Add as many times as you need.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 14),
                    for (final time in _reminderTimes) ...[
                      _ReminderTimeRow(
                        label: BrickScope.read(
                          context,
                        ).formatTime(context, time),
                        canRemove: _reminderTimes.length > 1,
                        onTap: () => _editReminderTime(time),
                        onRemove: () => _removeReminderTime(time),
                      ),
                      if (time != _reminderTimes.last)
                        const Divider(height: 18),
                    ],
                    const SizedBox(height: 12),
                    OutlineBrickButton(
                      label: 'Add another reminder',
                      icon: Icons.add_rounded,
                      onPressed: _addReminderTime,
                    ),
                  ],
                ],
              ),
            ),
            if (_reminderEnabled) ...[
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: BrickColors.surface.withValues(alpha: .72),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: BrickColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: BrickColors.muted,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Do not miss two. Brick quietly reminds you before a miss becomes a pattern.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            PrimaryBrickButton(
              label: isEditing ? 'Save Changes' : 'Create Brick',
              onPressed: _save,
            ),
            const SizedBox(height: 18),
            if (!isEditing)
              TextButton(
                onPressed: () {
                  Navigator.of(context).pushNamedAndRemoveUntil(
                    HomeScreen.routeName,
                    (route) => false,
                  );
                },
                child: Text(
                  "I'll do this later",
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(color: BrickColors.sage),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PromptField extends StatelessWidget {
  const _PromptField({required this.controller, required this.hintText});

  final TextEditingController controller;
  final String hintText;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      decoration: BoxDecoration(
        color: BrickColors.softSage.withValues(alpha: .36),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: BrickColors.sage.withValues(alpha: .38)),
      ),
      child: Center(
        child: TextField(
          controller: controller,
          inputFormatters: [
            LengthLimitingTextInputFormatter(Habit.textMaxLength),
          ],
          textInputAction: TextInputAction.next,
          textAlignVertical: TextAlignVertical.center,
          decoration: InputDecoration(
            hintText: hintText,
            border: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.zero,
            hintStyle: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: BrickColors.muted.withValues(alpha: .42),
              fontWeight: FontWeight.w500,
            ),
            suffixIcon: const Icon(
              Icons.edit_outlined,
              color: BrickColors.sage,
              size: 22,
            ),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 34,
              minHeight: 34,
            ),
          ),
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(color: BrickColors.sage),
          strutStyle: const StrutStyle(forceStrutHeight: true, height: 1.2),
        ),
      ),
    );
  }
}

class _VisualChoicePanel extends StatelessWidget {
  const _VisualChoicePanel({
    required this.selectedIconKey,
    required this.selectedColorKey,
    required this.suggestedIconKey,
    required this.availableColorKeys,
    required this.onIconSelected,
    required this.onColorSelected,
    required this.onUseSuggestion,
  });

  final String selectedIconKey;
  final String selectedColorKey;
  final String suggestedIconKey;
  final List<String> availableColorKeys;
  final ValueChanged<String> onIconSelected;
  final ValueChanged<String> onColorSelected;
  final VoidCallback onUseSuggestion;

  @override
  Widget build(BuildContext context) {
    final selectedColor = HabitVisuals.colorForKey(selectedColorKey);
    final availableColors = availableColorKeys.toSet();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: BrickColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: BrickColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Choose a color',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 3),
          Text(
            '${HabitVisuals.labelForColorKey(selectedColorKey)} foundation',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: BrickColors.muted),
          ),
          const SizedBox(height: 14),
          GridView.builder(
            key: const ValueKey('habit-color-grid'),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              mainAxisExtent: 48,
            ),
            itemCount: HabitVisuals.habitColorChoices.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemBuilder: (context, index) {
              final choice = HabitVisuals.habitColorChoices[index];
              return _ColorSwatchButton(
                choice: choice,
                selected: choice.key == selectedColorKey,
                enabled:
                    availableColors.contains(choice.key) ||
                    choice.key == selectedColorKey,
                onTap: () => onColorSelected(choice.key),
              );
            },
          ),
          const Divider(height: 34),
          Text(
            'Choose an icon',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 3),
          Text(
            HabitVisuals.labelForIconKey(selectedIconKey),
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: BrickColors.muted),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 224,
            child: GridView.builder(
              key: const ValueKey('habit-icon-grid'),
              scrollDirection: Axis.horizontal,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1,
              ),
              itemCount: HabitVisuals.habitIconChoices.length,
              physics: const BouncingScrollPhysics(),
              itemBuilder: (context, index) {
                final choice = HabitVisuals.habitIconChoices[index];
                return Tooltip(
                  message: choice.label,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => onIconSelected(choice.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      decoration: BoxDecoration(
                        color: choice.key == selectedIconKey
                            ? selectedColor
                            : BrickColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: choice.key == selectedIconKey
                              ? selectedColor
                              : BrickColors.border,
                          width: choice.key == selectedIconKey ? 2 : 1,
                        ),
                      ),
                      child: Icon(
                        choice.icon,
                        size: 25,
                        color: choice.key == selectedIconKey
                            ? BrickColors.surface
                            : selectedColor,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onUseSuggestion,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(HabitVisuals.iconForKey(suggestedIconKey), size: 18),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Suggested: ${HabitVisuals.labelForIconKey(suggestedIconKey)}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ColorSwatchButton extends StatelessWidget {
  const _ColorSwatchButton({
    required this.choice,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final HabitColorChoice choice;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = choice.color;
    return Tooltip(
      message: enabled ? choice.label : '${choice.label} is already used',
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: enabled ? onTap : null,
        child: AnimatedOpacity(
          opacity: enabled ? 1 : .38,
          duration: const Duration(milliseconds: 140),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: enabled ? .72 : .12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? BrickColors.charcoal : BrickColors.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Center(
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: BrickColors.surface.withValues(alpha: .85),
                    width: 2,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WeekdayChipPicker extends StatelessWidget {
  const _WeekdayChipPicker({
    required this.selectedWeekdays,
    required this.onChanged,
  });

  final List<int> selectedWeekdays;
  final ValueChanged<List<int>> onChanged;

  static const _days = [
    (DateTime.monday, 'Mon'),
    (DateTime.tuesday, 'Tue'),
    (DateTime.wednesday, 'Wed'),
    (DateTime.thursday, 'Thu'),
    (DateTime.friday, 'Fri'),
    (DateTime.saturday, 'Sat'),
    (DateTime.sunday, 'Sun'),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (weekday, label) in _days)
          ChoiceChip(
            selected: selectedWeekdays.contains(weekday),
            label: Text(label),
            showCheckmark: false,
            selectedColor: BrickColors.sage,
            backgroundColor: BrickColors.surface,
            labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: selectedWeekdays.contains(weekday)
                  ? BrickColors.surface
                  : BrickColors.charcoal,
              fontWeight: FontWeight.w500,
            ),
            side: BorderSide(
              color: selectedWeekdays.contains(weekday)
                  ? BrickColors.sage
                  : BrickColors.border,
            ),
            onSelected: (_) {
              final next = selectedWeekdays.contains(weekday)
                  ? [
                      for (final day in selectedWeekdays)
                        if (day != weekday) day,
                    ]
                  : [...selectedWeekdays, weekday];
              next.sort();
              onChanged(next);
            },
          ),
      ],
    );
  }
}

class _ReminderTimeRow extends StatelessWidget {
  const _ReminderTimeRow({
    required this.label,
    required this.canRemove,
    required this.onTap,
    required this.onRemove,
  });

  final String label;
  final bool canRemove;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Tooltip(
            message: 'Edit reminder time',
            child: Material(
              color: BrickColors.softSage.withValues(alpha: .38),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onTap,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 52),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: BrickColors.sage.withValues(alpha: .48),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        color: BrickColors.sage,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          label,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      const Icon(
                        Icons.edit_rounded,
                        color: BrickColors.sage,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (canRemove) ...[
          const SizedBox(width: 6),
          IconButton(
            tooltip: 'Remove reminder time',
            onPressed: onRemove,
            icon: const Icon(
              Icons.remove_circle_outline_rounded,
              color: BrickColors.danger,
            ),
          ),
        ],
      ],
    );
  }
}

class _ReminderTimePickerSheet extends StatelessWidget {
  const _ReminderTimePickerSheet({required this.initialTime});

  final TimeOfDay initialTime;

  static const _quickTimes = [
    TimeOfDay(hour: 6, minute: 30),
    TimeOfDay(hour: 8, minute: 0),
    TimeOfDay(hour: 12, minute: 0),
    TimeOfDay(hour: 18, minute: 0),
    TimeOfDay(hour: 21, minute: 0),
  ];

  @override
  Widget build(BuildContext context) {
    final state = BrickScope.read(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reminder time',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Choose a common time or set your own.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = (constraints.maxWidth - 10) / 2;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final time in _quickTimes)
                      SizedBox(
                        width: itemWidth,
                        height: 48,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: _sameTime(time, initialTime)
                                ? BrickColors.sage
                                : BrickColors.surface,
                            foregroundColor: _sameTime(time, initialTime)
                                ? BrickColors.surface
                                : BrickColors.charcoal,
                            side: BorderSide(
                              color: _sameTime(time, initialTime)
                                  ? BrickColors.sage
                                  : BrickColors.border,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: () => Navigator.of(context).pop(time),
                          child: Text(
                            state.formatTime(context, time),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            OutlineBrickButton(
              label: 'Pick another time',
              icon: Icons.schedule_rounded,
              onPressed: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: initialTime,
                  initialEntryMode: TimePickerEntryMode.dialOnly,
                  helpText: 'Choose reminder time',
                );
                if (picked == null || !context.mounted) return;
                Navigator.of(context).pop(picked);
              },
            ),
          ],
        ),
      ),
    );
  }

  static bool _sameTime(TimeOfDay a, TimeOfDay b) {
    return a.hour == b.hour && a.minute == b.minute;
  }
}

class _SuggestionChips extends StatelessWidget {
  const _SuggestionChips({required this.suggestions, required this.onSelected});

  final List<String> suggestions;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final suggestion in suggestions)
          ActionChip(
            label: Text(suggestion),
            onPressed: () => onSelected(suggestion),
            backgroundColor: BrickColors.background,
            side: const BorderSide(color: BrickColors.border),
            labelStyle: Theme.of(context).textTheme.labelMedium,
          ),
      ],
    );
  }
}
