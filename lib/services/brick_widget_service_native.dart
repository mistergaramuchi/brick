import 'package:home_widget/home_widget.dart';
import 'package:flutter/services.dart';

import '../models/habit.dart';
import '../models/habit_completion.dart';
import '../models/streak_restore.dart';
import '../models/widget_config.dart';
import 'habit_progress_service.dart';

enum WidgetPinRequestResult { added, denied, unsupported, unavailable }

class BrickWidgetService {
  static const appGroupId = 'group.com.almondapps.brick.widgets';
  static const _androidPackageId = 'com.almondapps.brick';
  static const iosWidgetName = 'BrickWidget';
  static const androidWidgetName = 'BrickWidgetMediumProvider';
  static const qualifiedAndroidWidgetName =
      '$_androidPackageId.BrickWidgetMediumProvider';
  static const _platform = MethodChannel('$_androidPackageId/widgets');

  static Future<void> initialize() async {
    try {
      await HomeWidget.setAppGroupId(
        appGroupId,
      ).timeout(const Duration(milliseconds: 300));
    } catch (_) {
      // Widget APIs are unavailable in tests and non-native Flutter shells.
    }
  }

  static Future<Uri?> initiallyLaunchedFromWidget() async {
    try {
      return await HomeWidget.initiallyLaunchedFromHomeWidget().timeout(
        const Duration(milliseconds: 300),
        onTimeout: () => null,
      );
    } catch (_) {
      return null;
    }
  }

  static Stream<Uri?> get widgetClicked {
    try {
      return HomeWidget.widgetClicked;
    } catch (_) {
      return const Stream.empty();
    }
  }

  static Future<void> sync({
    required List<Habit> habits,
    required List<WidgetConfig> configs,
    required List<HabitCompletion> completions,
    required List<StreakRestore> restores,
    required DateTime today,
  }) async {
    try {
      final activeHabits =
          habits.where((habit) => habit.status == HabitStatus.active).toList()
            ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

      for (final size in WidgetSize.values) {
        await _saveSizeData(
          size: size,
          activeHabits: activeHabits,
          configs: configs,
          completions: completions,
          restores: restores,
          today: today,
        );
        await HomeWidget.updateWidget(
          name: _androidWidgetNameFor(size),
          androidName: _androidWidgetNameFor(size),
          iOSName: iosWidgetName,
          qualifiedAndroidName: _qualifiedAndroidWidgetNameFor(size),
        ).timeout(const Duration(milliseconds: 300));
      }
    } catch (_) {
      // Widget APIs are unavailable in tests and non-native Flutter shells.
    }
  }

  static Future<WidgetPinRequestResult> requestPin({
    WidgetSize size = WidgetSize.medium,
  }) async {
    try {
      final supported =
          await HomeWidget.isRequestPinWidgetSupported().timeout(
            const Duration(milliseconds: 300),
            onTimeout: () => false,
          ) ??
          false;
      if (!supported) return WidgetPinRequestResult.unsupported;
      final result = await _platform
          .invokeMethod<String>('requestPinBrickWidget', {'size': size.name})
          .timeout(const Duration(seconds: 14), onTimeout: () => 'denied');
      return switch (result) {
        'added' => WidgetPinRequestResult.added,
        'denied' => WidgetPinRequestResult.denied,
        'unsupported' => WidgetPinRequestResult.unsupported,
        _ => WidgetPinRequestResult.unavailable,
      };
    } on MissingPluginException {
      return WidgetPinRequestResult.unsupported;
    } catch (_) {
      return WidgetPinRequestResult.unavailable;
    }
  }

  static Future<void> _save<T>(String key, T value) async {
    await HomeWidget.saveWidgetData<T>(
      key,
      value,
      appGroupId: appGroupId,
    ).timeout(const Duration(milliseconds: 300));
  }

  static Future<void> _saveSizeData({
    required WidgetSize size,
    required List<Habit> activeHabits,
    required List<WidgetConfig> configs,
    required List<HabitCompletion> completions,
    required List<StreakRestore> restores,
    required DateTime today,
  }) async {
    final prefix = _keyPrefix(size);
    final config = configs.reversed
        .where((candidate) => candidate.size == size)
        .cast<WidgetConfig?>()
        .firstWhere((_) => true, orElse: () => null);
    final widgetType = _effectiveWidgetType(size, config);
    await _save('${prefix}_widget_type', widgetType.name);

    if (widgetType == WidgetType.brickList) {
      final dueHabits = [
        for (final habit in activeHabits)
          if (HabitProgressService.isDue(habit, today)) habit,
      ];
      await _save('${prefix}_empty', dueHabits.isEmpty);
      await _save('${prefix}_habit_id', '');
      await _save('${prefix}_title', 'Today');
      await _save('${prefix}_icon_key', 'brick');
      await _save('${prefix}_streak', 0);
      await _save('${prefix}_completed_today', false);
      await _save('${prefix}_week_progress', '0000000');
      await _save('${prefix}_tap_to_complete', config?.tapToComplete ?? true);
      await _save(
        '${prefix}_list_ids',
        dueHabits.map((habit) => habit.id).join('|'),
      );
      await _save(
        '${prefix}_list_titles',
        dueHabits.map((habit) => habit.title).join('|'),
      );
      await _save(
        '${prefix}_list_icon_keys',
        dueHabits.map((habit) => habit.iconKey).join('|'),
      );
      await _save(
        '${prefix}_list_color_keys',
        dueHabits.map((habit) => habit.colorKey).join('|'),
      );
      await _save(
        '${prefix}_list_completed',
        dueHabits
            .map(
              (habit) =>
                  HabitProgressService.isCompleted(habit.id, today, completions)
                  ? '1'
                  : '0',
            )
            .join('|'),
      );
      return;
    }

    final singleConfig = widgetType == WidgetType.singleBrick ? config : null;
    final habit = config == null
        ? (activeHabits.isEmpty ? null : activeHabits.first)
        : activeHabits
              .where((item) => item.id == singleConfig?.habitId)
              .cast<Habit?>()
              .firstWhere((_) => true, orElse: () => null);

    if (habit == null) {
      await _save('${prefix}_empty', true);
      await _save('${prefix}_habit_id', '');
      await _save('${prefix}_title', 'Brick');
      await _save('${prefix}_icon_key', 'brick');
      await _save('${prefix}_streak', 0);
      await _save('${prefix}_completed_today', false);
      await _save('${prefix}_week_progress', '0000000');
      await _save('${prefix}_tap_to_complete', false);
      return;
    }

    final stats = HabitProgressService.statsFor(
      habit,
      completions,
      today,
      restores,
    );
    await _save('${prefix}_empty', false);
    await _save('${prefix}_habit_id', habit.id);
    await _save('${prefix}_title', habit.title);
    await _save('${prefix}_icon_key', habit.iconKey);
    await _save('${prefix}_streak', stats.currentStreak);
    await _save('${prefix}_completed_today', stats.completedToday);
    await _save(
      '${prefix}_week_progress',
      stats.weekCompletion.map((done) => done ? '1' : '0').join(),
    );
    await _save('${prefix}_tap_to_complete', config?.tapToComplete ?? true);
  }

  static String _keyPrefix(WidgetSize size) => 'brick_${size.name}';

  static WidgetType _effectiveWidgetType(
    WidgetSize size,
    WidgetConfig? config,
  ) {
    switch (size) {
      case WidgetSize.small:
        return WidgetType.singleBrick;
      case WidgetSize.medium:
        return config?.type ?? WidgetType.singleBrick;
      case WidgetSize.large:
        return WidgetType.brickList;
    }
  }

  static String _androidWidgetNameFor(WidgetSize size) {
    switch (size) {
      case WidgetSize.small:
        return 'BrickWidgetSmallProvider';
      case WidgetSize.medium:
        return 'BrickWidgetMediumProvider';
      case WidgetSize.large:
        return 'BrickWidgetLargeProvider';
    }
  }

  static String _qualifiedAndroidWidgetNameFor(WidgetSize size) {
    return '$_androidPackageId.${_androidWidgetNameFor(size)}';
  }
}
