import '../models/habit.dart';
import '../models/habit_completion.dart';
import '../models/streak_restore.dart';
import '../models/widget_config.dart';

enum WidgetPinRequestResult { added, denied, unsupported, unavailable }

class BrickWidgetService {
  static Future<void> initialize() async {}

  static Future<Uri?> initiallyLaunchedFromWidget() async => null;

  static Stream<Uri?> get widgetClicked => const Stream.empty();

  static Future<void> sync({
    required List<Habit> habits,
    required List<WidgetConfig> configs,
    required List<HabitCompletion> completions,
    required List<StreakRestore> restores,
    required DateTime today,
  }) async {}

  static Future<WidgetPinRequestResult> requestPin({
    WidgetSize size = WidgetSize.medium,
  }) async {
    return WidgetPinRequestResult.unsupported;
  }
}
