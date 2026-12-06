import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/app_settings.dart';
import '../models/habit.dart';
import '../models/habit_completion.dart';
import '../models/message_template.dart';
import 'habit_progress_service.dart';
import 'message_service.dart';
import 'notification_planner.dart';

enum BrickNotificationPermissionStatus { granted, denied, unknown }

enum BrickExactTimingStatus { available, needsPermission, notNeeded, unknown }

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();
  static final _messageService = MessageService();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  String? _lastError;

  String? get lastError => _lastError;

  Future<bool> initialize() async {
    if (_initialized) return true;
    try {
      tz.initializeTimeZones();
      await _setLocalTimeZone();
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = IOSInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const macos = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings = InitializationSettings(
        android: android,
        iOS: ios,
        macOS: macos,
      );
      await _plugin.initialize(settings: settings);
      _initialized = true;
      _lastError = null;
      return true;
    } catch (error) {
      _lastError = error.toString();
      // Notification APIs are unavailable in tests and some Flutter shells.
      return false;
    }
  }

  Future<BrickNotificationPermissionStatus> permissionStatus() async {
    if (!await initialize()) return BrickNotificationPermissionStatus.unknown;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final androidEnabled = await android?.areNotificationsEnabled();
      if (androidEnabled != null) {
        return androidEnabled
            ? BrickNotificationPermissionStatus.granted
            : BrickNotificationPermissionStatus.denied;
      }

      final web = _plugin
          .resolvePlatformSpecificImplementation<
            WebFlutterLocalNotificationsPlugin
          >();
      final webStatus = web?.permissionStatus;
      if (webStatus == WebNotificationPermission.granted) {
        return BrickNotificationPermissionStatus.granted;
      }
      if (webStatus == WebNotificationPermission.denied) {
        return BrickNotificationPermissionStatus.denied;
      }
    } catch (error) {
      _lastError = error.toString();
      return BrickNotificationPermissionStatus.unknown;
    }
    return BrickNotificationPermissionStatus.unknown;
  }

  Future<bool> requestPermission() async {
    if (!await initialize()) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final androidGranted = await android?.requestNotificationsPermission();
      if (androidGranted != null) return androidGranted;

      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final iosGranted = await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      if (iosGranted != null) return iosGranted;

      final macos = _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >();
      final macosGranted = await macos?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      if (macosGranted != null) return macosGranted;

      final web = _plugin
          .resolvePlatformSpecificImplementation<
            WebFlutterLocalNotificationsPlugin
          >();
      final webGranted = await web?.requestNotificationsPermission();
      if (webGranted != null) return webGranted;
    } catch (error) {
      _lastError = error.toString();
      return false;
    }
    return false;
  }

  Future<BrickExactTimingStatus> exactTimingStatus() async {
    if (!await initialize()) return BrickExactTimingStatus.unknown;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) return BrickExactTimingStatus.notNeeded;
      final canScheduleExact = await android.canScheduleExactNotifications();
      if (canScheduleExact == null) return BrickExactTimingStatus.unknown;
      return canScheduleExact
          ? BrickExactTimingStatus.available
          : BrickExactTimingStatus.needsPermission;
    } catch (error) {
      _lastError = error.toString();
      return BrickExactTimingStatus.unknown;
    }
  }

  Future<bool> requestExactTimingPermission() async {
    if (!await initialize()) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) return true;
      final granted = await android.requestExactAlarmsPermission();
      if (granted != null) return granted;
      final status = await exactTimingStatus();
      return status == BrickExactTimingStatus.available ||
          status == BrickExactTimingStatus.notNeeded;
    } catch (error) {
      _lastError = error.toString();
      return false;
    }
  }

  Future<void> syncHabitReminders({
    required AppSettings settings,
    required List<Habit> habits,
    required List<HabitCompletion> completions,
    required DateTime now,
  }) async {
    if (!settings.notificationsEnabled) {
      if (_initialized) {
        await _cancelBrickReminders();
      }
      return;
    }
    if (!await initialize()) return;
    try {
      await _cancelBrickReminders();
      final plans = NotificationPlanner.plansFor(
        settings: settings,
        habits: habits,
        completions: completions,
        now: now,
      );
      for (final plan in plans) {
        await _schedulePlan(plan, now, settings);
      }
    } catch (error) {
      _lastError = error.toString();
      // Keep reminder failures non-fatal for the local MVP.
    }
  }

  Future<bool> sendTestNotification() async {
    if (!await initialize()) return false;
    final when = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 10));
    try {
      await _plugin.zonedSchedule(
        id: _stableId('brick_test_notification'),
        title: 'Brick reminder',
        body: 'This is your 10 second test notification.',
        scheduledDate: when,
        notificationDetails: _notificationDetails(),
        androidScheduleMode: await _scheduleMode(preferExact: true),
        payload: 'brick://open?notification=test',
      );
      _lastError = null;
      return true;
    } catch (error) {
      _lastError = error.toString();
      return false;
    }
  }

  Future<int> pendingNotificationCount() async {
    if (!await initialize()) return 0;
    try {
      return (await _plugin.pendingNotificationRequests()).length;
    } catch (error) {
      _lastError = error.toString();
      return 0;
    }
  }

  Future<void> _schedulePlan(
    ReminderPlan plan,
    DateTime now,
    AppSettings settings,
  ) async {
    if (plan.kind == ReminderPlanKind.doNotMissTwo) {
      await _scheduleDoNotMissTwo(plan, settings);
      return;
    }

    final copy = _messageService.getMessage(
      eventType: MessageEventType.regularReminder,
      builderVoice: settings.builderVoice,
      context: {'brickName': plan.habit.title},
    );

    for (final time in plan.habit.reminderTimes) {
      if (plan.habit.frequency == HabitFrequency.daily) {
        final id = _stableId('${plan.habit.id}:daily:${_timeKey(time)}');
        final when = _nextOccurrence(
          weekday: now.weekday,
          time: time,
          now: now,
          skipToday: plan.skipToday,
        );
        await _plugin.zonedSchedule(
          id: id,
          title: copy.title,
          body: copy.body,
          scheduledDate: when,
          notificationDetails: _notificationDetails(),
          androidScheduleMode: await _scheduleMode(preferExact: true),
          matchDateTimeComponents: DateTimeComponents.time,
          payload:
              'brick://open?habitId=${plan.habit.id}&notification=reminder',
        );
        continue;
      }

      for (final weekday in plan.weekdays) {
        final id = _stableId('${plan.habit.id}:$weekday:${_timeKey(time)}');
        final when = _nextOccurrence(
          weekday: weekday,
          time: time,
          now: now,
          skipToday: plan.skipToday,
        );
        await _plugin.zonedSchedule(
          id: id,
          title: copy.title,
          body: copy.body,
          scheduledDate: when,
          notificationDetails: _notificationDetails(),
          androidScheduleMode: await _scheduleMode(preferExact: true),
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          payload:
              'brick://open?habitId=${plan.habit.id}&notification=reminder',
        );
      }
    }
  }

  Future<void> _scheduleDoNotMissTwo(
    ReminderPlan plan,
    AppSettings settings,
  ) async {
    final scheduled = plan.time;
    if (scheduled == null) return;
    final when = tz.TZDateTime.from(scheduled, tz.local);
    final copy = _messageService.getMessage(
      eventType: MessageEventType.doNotMissTwo,
      builderVoice: settings.builderVoice,
      context: {'brickName': plan.habit.title},
    );
    await _plugin.zonedSchedule(
      id: _stableId(
        '${plan.habit.id}:do_not_miss_two:${scheduled.toIso8601String()}',
      ),
      title: copy.title,
      body: copy.body,
      scheduledDate: when,
      notificationDetails: _notificationDetails(),
      androidScheduleMode: await _scheduleMode(preferExact: true),
      payload:
          'brick://open?habitId=${plan.habit.id}&notification=do_not_miss_two',
    );
  }

  tz.TZDateTime _nextOccurrence({
    required int weekday,
    required TimeOfDay time,
    required DateTime now,
    required bool skipToday,
  }) {
    final scheduled = nextOccurrenceDate(
      weekday: weekday,
      time: time,
      now: now,
      skipToday: skipToday,
    );
    return tz.TZDateTime.from(scheduled, tz.local);
  }

  @visibleForTesting
  static DateTime nextOccurrenceDate({
    required int weekday,
    required TimeOfDay time,
    required DateTime now,
    required bool skipToday,
  }) {
    var scheduled = DateTime(
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    final justMissedSameMinute =
        !skipToday &&
        scheduled.weekday == weekday &&
        !scheduled.isAfter(now) &&
        now.difference(scheduled) < const Duration(minutes: 1);
    if (justMissedSameMinute) {
      return now.add(const Duration(seconds: 10));
    }

    while (scheduled.weekday != weekday ||
        !scheduled.isAfter(now) ||
        (skipToday &&
            HabitProgressService.dateOnly(scheduled) ==
                HabitProgressService.dateOnly(now))) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  NotificationDetails _notificationDetails() {
    const android = AndroidNotificationDetails(
      'brick_reminders',
      'Brick reminders',
      channelDescription: 'Timed reminders for active bricks.',
      importance: Importance.high,
      priority: Priority.high,
    );
    const darwin = DarwinNotificationDetails();
    return const NotificationDetails(
      android: android,
      iOS: darwin,
      macOS: darwin,
    );
  }

  String _timeKey(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}${time.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _cancelBrickReminders() async {
    await _plugin.cancelAll();
  }

  Future<void> _setLocalTimeZone() async {
    try {
      final dynamic info = await FlutterTimezone.getLocalTimezone();
      final name = info is String
          ? info
          : (info.identifier as String?) ?? (info.name as String?) ?? 'UTC';
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
  }

  Future<AndroidScheduleMode> _scheduleMode({required bool preferExact}) async {
    if (!preferExact) return AndroidScheduleMode.inexactAllowWhileIdle;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final canScheduleExact = await android?.canScheduleExactNotifications();
      if (canScheduleExact == false) {
        return AndroidScheduleMode.inexactAllowWhileIdle;
      }
      return AndroidScheduleMode.exactAllowWhileIdle;
    } catch (_) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
  }

  int _stableId(String value) {
    var hash = 0;
    for (final codeUnit in value.codeUnits) {
      hash = (hash * 31 + codeUnit) & 0x7fffffff;
    }
    return hash;
  }
}
