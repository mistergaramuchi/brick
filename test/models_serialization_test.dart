import 'package:brick/models/habit.dart';
import 'package:brick/models/habit_completion.dart';
import 'package:brick/models/app_settings.dart';
import 'package:brick/models/streak_restore.dart';
import 'package:brick/models/support_purchase.dart';
import 'package:brick/models/user_profile.dart';
import 'package:brick/models/widget_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Habit serializes and deserializes', () {
    final habit = Habit(
      id: 'habit_123',
      userId: 'user_123',
      actionText: 'write',
      identityText: 'writer',
      frequency: HabitFrequency.daily,
      reminderEnabled: true,
      reminderTime: const TimeOfDay(hour: 8, minute: 15),
      smartReminderEnabled: true,
      streakGraceDays: 7,
      weeklyDueWeekday: DateTime.friday,
      selectedWeekdays: const [DateTime.monday, DateTime.friday],
      reminderTimes: const [
        TimeOfDay(hour: 8, minute: 15),
        TimeOfDay(hour: 18, minute: 0),
      ],
      iconKey: 'write',
      colorKey: 'sage',
      sortOrder: 1,
      status: HabitStatus.active,
      createdAt: DateTime(2026, 7, 1, 8),
      updatedAt: DateTime(2026, 7, 1, 9),
    );

    final decoded = Habit.fromJson(habit.toJson());

    expect(decoded.id, 'habit_123');
    expect(decoded.actionText, 'write');
    expect(decoded.identityText, 'writer');
    expect(decoded.frequency, HabitFrequency.daily);
    expect(decoded.reminderTime.hour, 8);
    expect(decoded.reminderTime.minute, 15);
    expect(decoded.weeklyDueWeekday, DateTime.friday);
    expect(decoded.selectedWeekdays, const [DateTime.monday, DateTime.friday]);
    expect(decoded.reminderTimes, hasLength(2));
    expect(decoded.reminderTimes.last.hour, 18);
    expect(decoded.iconKey, 'write');
    expect(decoded.colorKey, 'sage');
    expect(decoded.statement, 'Write');
  });

  test('UserProfile serializes and deserializes', () {
    final profile = UserProfile(
      id: 'local_1',
      displayName: 'Test Builder',
      authProvider: AuthProvider.local,
      profileIconKey: 'compass',
      streakSaves: 5,
      createdAt: DateTime(2026, 7, 1),
      updatedAt: DateTime(2026, 7, 1, 1),
    );

    final decoded = UserProfile.fromJson(profile.toJson());

    expect(decoded.id, 'local_1');
    expect(decoded.displayName, 'Test Builder');
    expect(decoded.authProvider, AuthProvider.local);
    expect(decoded.profileIconKey, 'compass');
    expect(decoded.streakSaves, 5);
  });

  test('HabitCompletion serializes and deserializes', () {
    final completion = HabitCompletion(
      id: 'completion_1',
      userId: 'user_1',
      habitId: 'habit_1',
      localDate: '2026-07-01',
      status: CompletionStatus.completed,
      completedAt: DateTime(2026, 7, 1, 8),
      createdAt: DateTime(2026, 7, 1, 8),
    );

    final decoded = HabitCompletion.fromJson(completion.toJson());

    expect(decoded.habitId, 'habit_1');
    expect(decoded.localDate, '2026-07-01');
    expect(decoded.status, CompletionStatus.completed);
    expect(decoded.completedAt, isNotNull);
  });

  test('WidgetConfig serializes and deserializes', () {
    final config = WidgetConfig(
      id: 'widget_1',
      userId: 'user_1',
      habitId: 'habit_1',
      size: WidgetSize.medium,
      tapToComplete: true,
      createdAt: DateTime(2026, 7, 1),
      updatedAt: DateTime(2026, 7, 1, 1),
    );

    final decoded = WidgetConfig.fromJson(config.toJson());

    expect(decoded.id, 'widget_1');
    expect(decoded.size, WidgetSize.medium);
    expect(decoded.tapToComplete, true);
  });

  test('AppSettings serializes and deserializes', () {
    const settings = AppSettings(
      timeFormat: TimeFormatPreference.twentyFourHour,
      onboardingComplete: true,
      hasSeenIntro: true,
      notificationsEnabled: true,
      builderVoice: BuilderVoice.sarcastic,
      showAuthOnLaunch: true,
      founderDisplayPreference: FounderDisplayPreference.nickname,
      founderNickname: 'Bricklayer',
    );

    final decoded = AppSettings.fromJson(settings.toJson());

    expect(decoded.timeFormat, TimeFormatPreference.twentyFourHour);
    expect(decoded.onboardingComplete, true);
    expect(decoded.hasSeenIntro, true);
    expect(decoded.notificationsEnabled, true);
    expect(decoded.builderVoice, BuilderVoice.sarcastic);
    expect(decoded.showAuthOnLaunch, true);
    expect(decoded.founderDisplayPreference, FounderDisplayPreference.nickname);
    expect(decoded.founderNickname, 'Bricklayer');
  });

  test('AppSettings maps removed warm builder voice to steady', () {
    final decoded = AppSettings.fromJson({
      'timeFormat': TimeFormatPreference.amPm.name,
      'builderVoice': 'warm',
    });

    expect(decoded.builderVoice, BuilderVoice.steady);
  });

  test('SupportPurchase serializes and deserializes', () {
    final purchase = SupportPurchase(
      id: 'purchase_1',
      productId: 'buy_builder_a_coffee',
      status: SupportPurchaseStatus.simulated,
      grantsRestore: true,
      createdAt: DateTime(2026, 7, 1),
    );

    final decoded = SupportPurchase.fromJson(purchase.toJson());

    expect(decoded.productId, 'buy_builder_a_coffee');
    expect(decoded.status, SupportPurchaseStatus.simulated);
    expect(decoded.grantsRestore, true);
  });

  test('StreakRestore serializes and deserializes', () {
    final restore = StreakRestore(
      id: 'restore_1',
      habitId: 'habit_1',
      restoredMissedDate: '2026-07-01',
      restoredAt: DateTime(2026, 7, 2),
      source: StreakRestoreSource.purchase,
      supportPurchaseId: 'purchase_1',
    );

    final decoded = StreakRestore.fromJson(restore.toJson());

    expect(decoded.habitId, 'habit_1');
    expect(decoded.restoredMissedDate, '2026-07-01');
    expect(decoded.source, StreakRestoreSource.purchase);
    expect(decoded.supportPurchaseId, 'purchase_1');
  });
}
