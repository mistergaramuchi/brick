import 'package:brick/models/app_settings.dart';
import 'package:brick/models/habit.dart';
import 'package:brick/models/habit_completion.dart';
import 'package:brick/models/streak_restore.dart';
import 'package:brick/models/support_purchase.dart';
import 'package:brick/models/user_profile.dart';
import 'package:brick/models/widget_config.dart';
import 'package:brick/repositories/cloud_brick_repository.dart';
import 'package:brick/repositories/local_brick_repository.dart';
import 'package:brick/services/auth_service.dart';
import 'package:brick/services/habit_progress_service.dart';
import 'package:brick/state/brick_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('new profiles do not seed default bricks', () async {
    final state = await _newState();

    await state.load();

    expect(state.habits, isEmpty);
    expect(state.shouldShowOnboarding, true);
    expect(state.streakSaves, 3);
  });

  test('coffee purchase adds one account streak save', () async {
    final state = await _newState();
    await state.load();

    final purchase = await state.buyCoffee();

    expect(purchase.grantsRestore, true);
    expect(state.streakSaves, 4);
    expect(state.supportPurchases, hasLength(1));
  });

  test('using a streak save consumes the account balance', () async {
    final now = DateTime(2026, 6, 8, 8);
    final habit = _habit(id: 'habit_write', userId: 'local_1').copyWith(
      createdAt: DateTime(2026, 6, 1),
      updatedAt: DateTime(2026, 6, 1),
    );
    final repo = _MemoryLocalBrickRepository(
      BrickSnapshot(
        userProfile: UserProfile(
          id: 'local_1',
          displayName: 'Test Builder',
          authProvider: AuthProvider.local,
          createdAt: DateTime(2026, 6, 1),
          updatedAt: DateTime(2026, 6, 1),
        ),
        habits: [habit],
        completions: const [],
        widgetConfigs: const [],
        appSettings: const AppSettings(
          onboardingComplete: true,
          hasSeenIntro: true,
        ),
        supportPurchases: const [],
        streakRestores: const [],
      ),
    );
    final state = BrickState(
      repository: repo,
      cloudRepository: _FakeCloudRepository(),
      authService: const _FakeAuthService(),
      nowProvider: () => now,
    );
    await state.load();
    final breakDate = state.unresolvedStreakBreakFor(habit);

    expect(breakDate, DateTime(2026, 6, 7));
    expect(await state.useStreakSave(habit.id, breakDate!), true);
    expect(state.streakSaves, 2);
    expect(state.streakRestores, hasLength(1));
    expect(state.streakRestores.single.source, StreakRestoreSource.streakSave);
    expect(state.unresolvedStreakBreakFor(habit), isNull);
  });

  test(
    'active brick limit counts active bricks and excludes archived',
    () async {
      final state = await _newState();

      for (var index = 0; index < BrickState.maxNonArchivedBricks; index++) {
        await state.createHabit(
          actionText: 'write $index',
          identityText: 'writer',
          frequency: HabitFrequency.daily,
          weeklyDueWeekday: DateTime.monday,
          reminderEnabled: true,
          reminderTime: const TimeOfDay(hour: 8, minute: 0),
          smartReminderEnabled: true,
        );
      }

      expect(state.nonArchivedBrickCount, BrickState.maxNonArchivedBricks);
      expect(state.canCreateBrick, false);
      expect(
        state.createHabit(
          actionText: 'read',
          identityText: 'reader',
          frequency: HabitFrequency.daily,
          weeklyDueWeekday: DateTime.monday,
          reminderEnabled: true,
          reminderTime: const TimeOfDay(hour: 8, minute: 0),
          smartReminderEnabled: true,
        ),
        throwsA(isA<BrickLimitReachedException>()),
      );

      await state.setHabitStatus(state.habits.first.id, HabitStatus.archived);

      expect(state.nonArchivedBrickCount, BrickState.maxNonArchivedBricks - 1);
      expect(state.canCreateBrick, true);
      expect(state.archivedHabits.length, 1);
    },
  );

  test('new bricks receive unique foundation colors', () async {
    final state = await _newState();

    for (var index = 0; index < 4; index++) {
      await state.createHabit(
        actionText: 'write $index',
        identityText: 'writer',
        frequency: HabitFrequency.daily,
        weeklyDueWeekday: DateTime.monday,
        reminderEnabled: true,
        reminderTime: const TimeOfDay(hour: 8, minute: 0),
        smartReminderEnabled: true,
      );
    }

    final colorKeys = state.nonArchivedBricks
        .map((habit) => habit.colorKey)
        .toList();
    expect(colorKeys.toSet(), hasLength(colorKeys.length));
    expect(colorKeys.take(3), ['sage', 'blue', 'sand']);
  });

  test('new bricks can be saved without reminders', () async {
    final state = await _newState();

    final habit = await state.createHabit(
      actionText: 'walk',
      identityText: 'calmer',
      frequency: HabitFrequency.daily,
      weeklyDueWeekday: DateTime.monday,
      reminderEnabled: false,
      reminderTime: const TimeOfDay(hour: 8, minute: 0),
      smartReminderEnabled: false,
    );

    expect(habit.reminderEnabled, false);
    expect(habit.smartReminderEnabled, false);
    expect(state.habits.single.reminderEnabled, false);
    expect(state.habits.single.smartReminderEnabled, false);
  });

  test('habit activity and identity are limited to 30 characters', () async {
    final state = await _newState();

    final habit = await state.createHabit(
      actionText: '123456789012345678901234567890extra',
      identityText: 'abcdefghijklmnopqrstuvwxyz1234extra',
      frequency: HabitFrequency.daily,
      weeklyDueWeekday: DateTime.monday,
      reminderEnabled: false,
      reminderTime: const TimeOfDay(hour: 8, minute: 0),
      smartReminderEnabled: false,
    );

    expect(habit.actionText, '123456789012345678901234567890');
    expect(habit.identityText, 'abcdefghijklmnopqrstuvwxyz1234');
  });

  test('restoring archived brick respects active brick limit', () async {
    final state = await _newState();

    final archived = await state.createHabit(
      actionText: 'read',
      identityText: 'reader',
      frequency: HabitFrequency.daily,
      weeklyDueWeekday: DateTime.monday,
      reminderEnabled: true,
      reminderTime: const TimeOfDay(hour: 8, minute: 0),
      smartReminderEnabled: true,
    );
    await state.archiveHabit(archived.id);

    for (var index = 0; index < BrickState.maxNonArchivedBricks; index++) {
      await state.createHabit(
        actionText: 'write $index',
        identityText: 'writer',
        frequency: HabitFrequency.daily,
        weeklyDueWeekday: DateTime.monday,
        reminderEnabled: true,
        reminderTime: const TimeOfDay(hour: 8, minute: 0),
        smartReminderEnabled: true,
      );
    }

    expect(
      state.restoreArchivedHabit(archived.id),
      throwsA(isA<BrickLimitReachedException>()),
    );
  });

  testWidgets('time format setting controls display formatting', (
    tester,
  ) async {
    final state = await _newState();
    late BuildContext capturedContext;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            capturedContext = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(
      state.formatTime(capturedContext, const TimeOfDay(hour: 14, minute: 5)),
      '2:05 PM',
    );

    await state.updateTimeFormat(TimeFormatPreference.twentyFourHour);

    expect(
      state.formatTime(capturedContext, const TimeOfDay(hour: 14, minute: 5)),
      '14:05',
    );
  });

  test('complete onboarding stores builder voice', () async {
    final state = await _newState();

    await state.completeOnboarding(
      displayName: 'Test Builder',
      timeFormat: TimeFormatPreference.twentyFourHour,
      builderVoice: BuilderVoice.sarcastic,
    );

    expect(state.builderVoice, BuilderVoice.sarcastic);
    expect(state.shouldShowOnboarding, false);
  });

  test('custom onboarding name survives another Google auth refresh', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalBrickRepository(preferences: prefs);
    final cloud = _FakeCloudRepository();
    final state = BrickState(
      repository: repo,
      cloudRepository: cloud,
      authService: _FakeAuthService(
        signInUser: const AuthenticatedUser(
          id: 'firebase_1',
          displayName: 'Google Builder',
          email: 'builder@example.com',
        ),
      ),
      nowProvider: () => DateTime(2026, 7, 1, 8),
    );
    await state.load();
    await state.signInWithGoogle();

    await state.completeOnboarding(
      displayName: 'Chosen Builder',
      timeFormat: TimeFormatPreference.amPm,
    );
    await state.signInWithGoogle();

    expect(state.displayName, 'Chosen Builder');
    expect(cloud.saved?.userProfile?.displayName, 'Chosen Builder');
  });

  test('profile name editing persists locally and to the cloud', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalBrickRepository(preferences: prefs);
    final cloud = _FakeCloudRepository();
    final state = BrickState(
      repository: repo,
      cloudRepository: cloud,
      authService: _FakeAuthService(
        signInUser: const AuthenticatedUser(
          id: 'firebase_1',
          displayName: 'Google Builder',
          email: 'builder@example.com',
        ),
      ),
      nowProvider: () => DateTime(2026, 7, 1, 8),
    );
    await state.load();
    await state.signInWithGoogle();

    await state.updateDisplayName('Brick Name');

    expect(state.displayName, 'Brick Name');
    expect((await repo.load()).userProfile?.displayName, 'Brick Name');
    expect(cloud.saved?.userProfile?.displayName, 'Brick Name');
  });

  test('newer local Brick name wins over a stale cloud profile', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalBrickRepository(preferences: prefs);
    final cloudTime = DateTime(2026, 7, 1, 8);
    final localTime = DateTime(2026, 7, 1, 9);
    await repo.saveProfile(
      UserProfile(
        id: 'firebase_1',
        displayName: 'Chosen Builder',
        email: 'builder@example.com',
        authProvider: AuthProvider.google,
        createdAt: cloudTime,
        updatedAt: localTime,
      ),
    );
    await repo.saveSettings(
      const AppSettings(onboardingComplete: true, preferLocalSession: false),
    );
    final cloud = _FakeCloudRepository(
      snapshots: {
        'firebase_1': BrickSnapshot(
          userProfile: UserProfile(
            id: 'firebase_1',
            displayName: 'Google Builder',
            email: 'builder@example.com',
            authProvider: AuthProvider.google,
            createdAt: cloudTime,
            updatedAt: cloudTime,
          ),
          habits: const [],
          completions: const [],
          widgetConfigs: const [],
          appSettings: const AppSettings(
            onboardingComplete: true,
            preferLocalSession: false,
          ),
          supportPurchases: const [],
          streakRestores: const [],
        ),
      },
    );
    final state = BrickState(
      repository: repo,
      cloudRepository: cloud,
      authService: _FakeAuthService(
        signInUser: const AuthenticatedUser(
          id: 'firebase_1',
          displayName: 'Google Builder',
          email: 'builder@example.com',
        ),
      ),
      nowProvider: () => DateTime(2026, 7, 1, 10),
    );
    await state.load();

    await state.signInWithGoogle();

    expect(state.displayName, 'Chosen Builder');
    expect(cloud.saved?.userProfile?.displayName, 'Chosen Builder');
  });

  test('profile icon is stored locally', () async {
    final state = await _newState();

    await state.updateProfileIcon('compass');

    expect(state.profileIconKey, 'compass');
  });

  test('sign in later clears cached Google session state', () async {
    final now = DateTime(2026, 7, 1, 8);
    final repo = _MemoryLocalBrickRepository(
      BrickSnapshot(
        userProfile: UserProfile(
          id: 'firebase_1',
          displayName: 'Google Builder',
          email: 'builder@example.com',
          authProvider: AuthProvider.google,
          createdAt: now,
          updatedAt: now,
        ),
        habits: [_habit(id: 'habit_google', userId: 'firebase_1')],
        completions: const [],
        widgetConfigs: const [],
        appSettings: const AppSettings(
          onboardingComplete: true,
          hasSeenIntro: true,
        ),
        supportPurchases: const [],
        streakRestores: const [],
      ),
    );

    final auth = _RecordingAuthService();
    final state = BrickState(
      repository: repo,
      cloudRepository: _FakeCloudRepository(),
      authService: auth,
      nowProvider: () => now,
    );
    await state.load();

    expect(state.isGoogleConnected, true);

    await state.continueWithLocalProfile();

    expect(auth.signOutCalls, 1);
    expect(state.userProfile?.authProvider, AuthProvider.local);
    expect(state.userProfile?.email, isNull);
    expect(state.isGoogleConnected, false);
    expect(state.appSettings.preferLocalSession, true);
    expect(state.habits, isEmpty);
    expect(state.shouldShowOnboarding, true);
  });

  test(
    'new Google sign-in starts clean when no Firestore record exists',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalBrickRepository(preferences: prefs);
      final now = DateTime(2026, 7, 1, 8);
      final habit = _habit(id: 'habit_write', userId: 'local_1');
      final completion = _completion(habit.id, 'local_1', now);
      final config = WidgetConfig(
        id: 'widget_1',
        userId: 'local_1',
        habitId: habit.id,
        size: WidgetSize.medium,
        tapToComplete: true,
        createdAt: now,
        updatedAt: now,
      );
      await repo.saveProfile(
        UserProfile(
          id: 'local_1',
          displayName: 'Local Builder',
          authProvider: AuthProvider.local,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repo.saveHabits([habit]);
      await repo.saveCompletions([completion]);
      await repo.saveWidgetConfigs([config]);
      await repo.saveSettings(
        const AppSettings(onboardingComplete: true, hasSeenIntro: true),
      );

      final state = BrickState(
        repository: repo,
        cloudRepository: _FakeCloudRepository(),
        authService: _FakeAuthService(
          signInUser: const AuthenticatedUser(
            id: 'firebase_1',
            displayName: 'Google Builder',
            email: 'builder@example.com',
          ),
        ),
        nowProvider: () => now,
      );
      await state.load();

      final result = await state.signInWithGoogle();

      expect(result.status, AuthResultStatus.success);
      expect(state.userProfile?.id, 'firebase_1');
      expect(state.userProfile?.authProvider, AuthProvider.google);
      expect(state.habits, isEmpty);
      expect(state.completions, isEmpty);
      expect(state.widgetConfigs, isEmpty);
      expect(state.shouldShowOnboarding, true);
    },
  );

  test('failed provider cloud read preserves the local session', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalBrickRepository(preferences: prefs);
    final now = DateTime(2026, 7, 1, 8);
    await repo.saveProfile(
      UserProfile(
        id: 'local_1',
        authProvider: AuthProvider.local,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.saveHabits([_habit(id: 'habit_local', userId: 'local_1')]);
    await repo.saveSettings(
      const AppSettings(
        onboardingComplete: true,
        preferLocalSession: true,
        showAuthOnLaunch: true,
      ),
    );
    final cloud = _FakeCloudRepository()..failLoads = true;
    final state = BrickState(
      repository: repo,
      cloudRepository: cloud,
      authService: const _FakeAuthService(
        signInUser: AuthenticatedUser(id: 'firebase_1'),
      ),
      nowProvider: () => now,
    );
    await state.load();

    final result = await state.signInWithGoogle();

    expect(result.status, AuthResultStatus.error);
    expect(state.userProfile?.id, 'local_1');
    expect(state.habits.single.id, 'habit_local');
    expect(state.appSettings.preferLocalSession, true);
    final persisted = await repo.load();
    expect(persisted.userProfile?.id, 'local_1');
    expect(persisted.habits.single.id, 'habit_local');
    expect(persisted.appSettings.showAuthOnLaunch, true);
    expect(cloud.saved, isNull);
  });

  test('offline startup keeps local edits from replacing cloud data', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalBrickRepository(preferences: prefs);
    final now = DateTime(2026, 7, 1, 8);
    const authUser = AuthenticatedUser(id: 'firebase_1');
    await repo.saveProfile(
      UserProfile(
        id: authUser.id,
        authProvider: AuthProvider.google,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.saveHabits([_habit(id: 'habit_cloud', userId: authUser.id)]);
    final cloud = _FakeCloudRepository()..failLoads = true;
    final state = BrickState(
      repository: repo,
      cloudRepository: cloud,
      authService: const _FakeAuthService(
        existingUser: authUser,
        signInUser: authUser,
      ),
      nowProvider: () => now,
    );

    await state.load();
    await state.updateDisplayName('Offline Builder');

    expect(state.isLoaded, true);
    expect(state.habits.single.id, 'habit_cloud');
    expect((await repo.load()).userProfile?.displayName, 'Offline Builder');
    expect(cloud.saved, isNull);

    cloud.failLoads = false;
    final retry = await state.signInWithGoogle();

    expect(retry.status, AuthResultStatus.success);
    expect(cloud.saved?.habits.single.id, 'habit_cloud');
    expect(cloud.saved?.userProfile?.displayName, 'Offline Builder');
  });

  test(
    'sign out returns to explicit auth choice without deleting local data',
    () async {
      final now = DateTime(2026, 7, 1, 8);
      final repo = _MemoryLocalBrickRepository(
        BrickSnapshot(
          userProfile: UserProfile(
            id: 'firebase_1',
            displayName: 'Google Builder',
            email: 'builder@example.com',
            authProvider: AuthProvider.google,
            createdAt: now,
            updatedAt: now,
          ),
          habits: [_habit(id: 'habit_google', userId: 'firebase_1')],
          completions: const [],
          widgetConfigs: const [],
          appSettings: const AppSettings(
            onboardingComplete: true,
            hasSeenIntro: true,
            preferLocalSession: false,
          ),
          supportPurchases: const [],
          streakRestores: const [],
        ),
      );
      final auth = _RecordingAuthService();
      final state = BrickState(
        repository: repo,
        cloudRepository: _FakeCloudRepository(),
        authService: auth,
        nowProvider: () => now,
      );

      await state.load();
      await state.signOut();

      expect(auth.signOutCalls, 1);
      expect(state.isGoogleConnected, false);
      expect(state.appSettings.preferLocalSession, true);
      expect(state.appSettings.showAuthOnLaunch, true);
      expect(state.shouldShowOnboarding, false);
      expect(state.habits.single.userId, startsWith('local_'));
    },
  );

  test('starting a new local account clears local-only data', () async {
    final now = DateTime(2026, 7, 1, 8);
    final repo = _MemoryLocalBrickRepository(
      BrickSnapshot(
        userProfile: UserProfile(
          id: 'local_1',
          displayName: 'Local Builder',
          authProvider: AuthProvider.local,
          createdAt: now,
          updatedAt: now,
        ),
        habits: [_habit(id: 'habit_local', userId: 'local_1')],
        completions: [_completion('habit_local', 'local_1', now)],
        widgetConfigs: const [],
        appSettings: const AppSettings(
          onboardingComplete: true,
          hasSeenIntro: true,
          preferLocalSession: true,
          showAuthOnLaunch: true,
        ),
        supportPurchases: const [],
        streakRestores: const [],
      ),
    );
    final auth = _RecordingAuthService();
    final state = BrickState(
      repository: repo,
      cloudRepository: _FakeCloudRepository(),
      authService: auth,
      nowProvider: () => now,
    );

    await state.load();
    await state.startNewLocalAccount();

    expect(auth.signOutCalls, 0);
    expect(state.userProfile?.authProvider, AuthProvider.local);
    expect(state.habits, isEmpty);
    expect(state.completions, isEmpty);
    expect(state.widgetConfigs, isEmpty);
    expect(state.shouldShowOnboarding, true);
    expect(state.appSettings.showAuthOnLaunch, false);
  });

  test('returning Google sign-in loads Firestore record', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalBrickRepository(preferences: prefs);
    final now = DateTime(2026, 7, 1, 8);
    final habit = _habit(id: 'habit_lift', userId: 'firebase_1');
    final localWidgetCompletion = _completion(habit.id, 'firebase_1', now);
    await repo.saveCompletions([localWidgetCompletion]);

    final cloud = _FakeCloudRepository(
      snapshots: {
        'firebase_1': BrickSnapshot(
          userProfile: UserProfile(
            id: 'firebase_1',
            displayName: 'Cloud Builder',
            authProvider: AuthProvider.google,
            createdAt: now,
            updatedAt: now,
          ),
          habits: [habit],
          completions: const [],
          widgetConfigs: const [],
          appSettings: const AppSettings(
            onboardingComplete: true,
            hasSeenIntro: true,
            preferLocalSession: false,
          ),
          supportPurchases: const [],
          streakRestores: const [],
        ),
      },
    );
    final state = BrickState(
      repository: repo,
      cloudRepository: cloud,
      authService: _FakeAuthService(
        signInUser: const AuthenticatedUser(
          id: 'firebase_1',
          displayName: 'Google Builder',
          email: 'builder@example.com',
        ),
      ),
      nowProvider: () => now,
    );
    await state.load();

    final result = await state.signInWithGoogle();

    expect(result.status, AuthResultStatus.success);
    expect(state.displayName, 'Cloud Builder');
    expect(state.shouldShowOnboarding, false);
    expect(state.habits.single.id, 'habit_lift');
    expect(state.completions.single.habitId, 'habit_lift');
    expect(cloud.saved?.completions.single.habitId, 'habit_lift');
  });

  test('Apple sign-in uses the cloud account path', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalBrickRepository(preferences: prefs);
    final now = DateTime(2026, 7, 1, 8);
    final state = BrickState(
      repository: repo,
      cloudRepository: _FakeCloudRepository(),
      authService: _FakeAuthService(
        signInUser: const AuthenticatedUser(
          id: 'apple_1',
          provider: AuthProvider.apple,
          displayName: 'Apple Builder',
          email: 'apple@example.com',
        ),
      ),
      nowProvider: () => now,
    );
    await state.load();

    final result = await state.signInWithApple();

    expect(result.status, AuthResultStatus.success);
    expect(state.userProfile?.id, 'apple_1');
    expect(state.userProfile?.authProvider, AuthProvider.apple);
    expect(state.isAppleConnected, true);
    expect(state.isGoogleConnected, false);
  });

  test('delete brick removes local related records', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = LocalBrickRepository(preferences: prefs);
    final now = DateTime(2026, 7, 1, 8);
    final habit = _habit(id: 'habit_write', userId: 'local_1');
    final completion = _completion(habit.id, 'local_1', now);
    final config = WidgetConfig(
      id: 'widget_1',
      userId: 'local_1',
      habitId: habit.id,
      size: WidgetSize.medium,
      tapToComplete: true,
      createdAt: now,
      updatedAt: now,
    );
    await repo.saveProfile(
      UserProfile(
        id: 'local_1',
        displayName: 'Local Builder',
        authProvider: AuthProvider.local,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo.saveHabits([habit]);
    await repo.saveCompletions([completion]);
    await repo.saveWidgetConfigs([config]);

    final state = BrickState(
      repository: repo,
      cloudRepository: _FakeCloudRepository(),
      authService: const _FakeAuthService(),
      nowProvider: () => now,
    );
    await state.load();
    await state.deleteHabit(habit.id);

    expect(state.habits, isEmpty);
    expect(state.completions, isEmpty);
    expect(state.widgetConfigs, isEmpty);
  });

  test('past completions can be corrected for seven days only', () async {
    final now = DateTime(2026, 7, 15, 18);
    final habit = _habit(id: 'habit_write', userId: 'local_1').copyWith(
      createdAt: DateTime(2026, 6, 1),
      updatedAt: DateTime(2026, 6, 1),
    );
    final repo = _MemoryLocalBrickRepository(
      BrickSnapshot(
        userProfile: UserProfile(
          id: 'local_1',
          displayName: 'Test Builder',
          authProvider: AuthProvider.local,
          createdAt: DateTime(2026, 6, 1),
          updatedAt: DateTime(2026, 6, 1),
        ),
        habits: [habit],
        completions: const [],
        widgetConfigs: const [],
        appSettings: const AppSettings(
          onboardingComplete: true,
          hasSeenIntro: true,
        ),
        supportPurchases: const [],
        streakRestores: const [],
      ),
    );
    final state = BrickState(
      repository: repo,
      cloudRepository: _FakeCloudRepository(),
      authService: const _FakeAuthService(),
      nowProvider: () => now,
    );
    await state.load();

    final seventhDay = state.today.subtract(const Duration(days: 7));
    final eighthDay = state.today.subtract(const Duration(days: 8));

    expect(state.canEditCompletionOn(habit, seventhDay), true);
    expect(await state.toggleCompletionOn(habit.id, seventhDay), true);
    expect(state.isCompletedOn(habit.id, seventhDay), true);
    expect(repo.snapshot.completions, hasLength(1));

    expect(await state.toggleCompletionOn(habit.id, seventhDay), true);
    expect(state.isCompletedOn(habit.id, seventhDay), false);
    expect(repo.snapshot.completions, isEmpty);

    expect(state.canEditCompletionOn(habit, eighthDay), false);
    expect(await state.toggleCompletionOn(habit.id, eighthDay), false);
    expect(
      await state.toggleCompletionOn(
        habit.id,
        state.today.add(const Duration(days: 1)),
      ),
      false,
    );
    expect(repo.snapshot.completions, isEmpty);
  });

  test(
    'saving a widget config replaces the selected brick for that size',
    () async {
      final state = await _newState();
      final write = await state.createHabit(
        actionText: 'write',
        identityText: 'writer',
        frequency: HabitFrequency.daily,
        weeklyDueWeekday: DateTime.monday,
        reminderEnabled: true,
        reminderTime: const TimeOfDay(hour: 8, minute: 0),
        smartReminderEnabled: true,
      );
      final read = await state.createHabit(
        actionText: 'read',
        identityText: 'reader',
        frequency: HabitFrequency.daily,
        weeklyDueWeekday: DateTime.monday,
        reminderEnabled: true,
        reminderTime: const TimeOfDay(hour: 8, minute: 0),
        smartReminderEnabled: true,
      );

      await state.saveWidgetConfig(
        habitId: write.id,
        size: WidgetSize.medium,
        tapToComplete: true,
      );
      await state.saveWidgetConfig(
        habitId: read.id,
        size: WidgetSize.medium,
        tapToComplete: false,
      );

      expect(state.widgetConfigs, hasLength(1));
      expect(state.widgetConfigs.single.habitId, read.id);
      expect(state.widgetConfigs.single.tapToComplete, false);
    },
  );

  test('widget milestone deeplink is queued for the app shell', () async {
    final state = await _newState();
    await state.load();
    final habit = await state.createHabit(
      actionText: 'write',
      identityText: 'writer',
      frequency: HabitFrequency.daily,
      weeklyDueWeekday: DateTime.monday,
      reminderEnabled: true,
      reminderTime: const TimeOfDay(hour: 8, minute: 0),
      smartReminderEnabled: true,
    );

    await state.handleWidgetUri(
      Uri.parse('brick://milestone?habitId=${habit.id}'),
    );

    expect(state.takePendingMilestoneHabitId(), habit.id);
    expect(state.takePendingMilestoneHabitId(), isNull);
  });

  test('testing helper seeds and clears up to 1000 placed bricks', () async {
    final state = await _newState();
    final habit = await state.createHabit(
      actionText: 'write',
      identityText: 'writer',
      frequency: HabitFrequency.daily,
      weeklyDueWeekday: DateTime.monday,
      reminderEnabled: true,
      reminderTime: const TimeOfDay(hour: 8, minute: 0),
      smartReminderEnabled: true,
    );

    final result = await state.addTestBricks(habit.id, 1001);

    expect(result.added, 1000);
    expect(result.totalPlaced, 1000);
    expect(result.capped, true);
    expect(state.completions, hasLength(1000));
    expect(state.statsFor(state.habits.single).totalPlaced, 1000);

    final extra = await state.addTestBricks(habit.id, 1);

    expect(extra.added, 0);
    expect(extra.totalPlaced, 1000);
    expect(extra.capped, true);

    final removed = await state.clearBrickCompletions(habit.id);

    expect(removed, 1000);
    expect(state.completions, isEmpty);
    expect(state.statsFor(state.habits.single).totalPlaced, 0);
  });

  test('foundation target ladder advances after 66', () {
    expect(HabitProgressService.foundationTargetFor(0), 66);
    expect(HabitProgressService.foundationTargetFor(65), 66);
    expect(HabitProgressService.foundationTargetFor(66), 100);
    expect(HabitProgressService.foundationTargetFor(100), 200);
    expect(HabitProgressService.foundationTargetFor(2500), 3000);
    expect(HabitProgressService.foundationTargetFor(3000), 3500);
  });
}

Future<BrickState> _newState() async {
  final prefs = await SharedPreferences.getInstance();
  return BrickState(
    repository: LocalBrickRepository(preferences: prefs),
    cloudRepository: _FakeCloudRepository(),
    authService: const _FakeAuthService(),
    nowProvider: () => DateTime(2026, 7, 1, 8),
  );
}

Habit _habit({required String id, required String userId}) {
  final now = DateTime(2026, 7, 1, 8);
  return Habit(
    id: id,
    userId: userId,
    actionText: 'write',
    identityText: 'writer',
    frequency: HabitFrequency.daily,
    reminderEnabled: true,
    reminderTime: const TimeOfDay(hour: 8, minute: 0),
    smartReminderEnabled: true,
    streakGraceDays: 7,
    weeklyDueWeekday: DateTime.monday,
    selectedWeekdays: const [
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
      DateTime.saturday,
      DateTime.sunday,
    ],
    reminderTimes: const [TimeOfDay(hour: 8, minute: 0)],
    iconKey: 'write',
    colorKey: 'sage',
    sortOrder: 1,
    status: HabitStatus.active,
    createdAt: now,
    updatedAt: now,
  );
}

HabitCompletion _completion(String habitId, String userId, DateTime date) {
  return HabitCompletion(
    id: 'completion_${habitId}_${HabitProgressService.localDateKey(date)}',
    userId: userId,
    habitId: habitId,
    localDate: HabitProgressService.localDateKey(date),
    status: CompletionStatus.completed,
    completedAt: date,
    createdAt: date,
  );
}

class _FakeAuthService implements BrickAuthService {
  const _FakeAuthService({this.existingUser, this.signInUser});

  final AuthenticatedUser? existingUser;
  final AuthenticatedUser? signInUser;

  @override
  Future<AuthenticatedUser?> currentUser() async => existingUser;

  @override
  Future<AuthResult> signInWithGoogle() async {
    final user = signInUser;
    return user == null
        ? const AuthResult.cancelled()
        : AuthResult.success(user);
  }

  @override
  Future<AuthResult> signInWithApple() async {
    final user = signInUser;
    return user == null
        ? const AuthResult.cancelled()
        : AuthResult.success(
            AuthenticatedUser(
              id: user.id,
              provider: AuthProvider.apple,
              displayName: user.displayName,
              email: user.email,
              photoUrl: user.photoUrl,
            ),
          );
  }

  @override
  Future<void> signOut() async {}
}

class _RecordingAuthService extends _FakeAuthService {
  int signOutCalls = 0;

  @override
  Future<void> signOut() async {
    signOutCalls += 1;
  }
}

class _MemoryLocalBrickRepository extends LocalBrickRepository {
  _MemoryLocalBrickRepository(this.snapshot);

  BrickSnapshot snapshot;

  @override
  Future<BrickSnapshot> load() async => snapshot;

  @override
  Future<void> saveProfile(UserProfile profile) async {
    snapshot = BrickSnapshot(
      userProfile: profile,
      habits: snapshot.habits,
      completions: snapshot.completions,
      widgetConfigs: snapshot.widgetConfigs,
      appSettings: snapshot.appSettings,
      supportPurchases: snapshot.supportPurchases,
      streakRestores: snapshot.streakRestores,
    );
  }

  @override
  Future<void> saveHabits(List<Habit> habits) async {
    snapshot = BrickSnapshot(
      userProfile: snapshot.userProfile,
      habits: habits,
      completions: snapshot.completions,
      widgetConfigs: snapshot.widgetConfigs,
      appSettings: snapshot.appSettings,
      supportPurchases: snapshot.supportPurchases,
      streakRestores: snapshot.streakRestores,
    );
  }

  @override
  Future<void> saveCompletions(List<HabitCompletion> completions) async {
    snapshot = BrickSnapshot(
      userProfile: snapshot.userProfile,
      habits: snapshot.habits,
      completions: completions,
      widgetConfigs: snapshot.widgetConfigs,
      appSettings: snapshot.appSettings,
      supportPurchases: snapshot.supportPurchases,
      streakRestores: snapshot.streakRestores,
    );
  }

  @override
  Future<void> saveWidgetConfigs(List<WidgetConfig> configs) async {
    snapshot = BrickSnapshot(
      userProfile: snapshot.userProfile,
      habits: snapshot.habits,
      completions: snapshot.completions,
      widgetConfigs: configs,
      appSettings: snapshot.appSettings,
      supportPurchases: snapshot.supportPurchases,
      streakRestores: snapshot.streakRestores,
    );
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    snapshot = BrickSnapshot(
      userProfile: snapshot.userProfile,
      habits: snapshot.habits,
      completions: snapshot.completions,
      widgetConfigs: snapshot.widgetConfigs,
      appSettings: settings,
      supportPurchases: snapshot.supportPurchases,
      streakRestores: snapshot.streakRestores,
    );
  }

  @override
  Future<void> saveSupportPurchases(List<SupportPurchase> purchases) async {
    snapshot = BrickSnapshot(
      userProfile: snapshot.userProfile,
      habits: snapshot.habits,
      completions: snapshot.completions,
      widgetConfigs: snapshot.widgetConfigs,
      appSettings: snapshot.appSettings,
      supportPurchases: purchases,
      streakRestores: snapshot.streakRestores,
    );
  }

  @override
  Future<void> saveStreakRestores(List<StreakRestore> restores) async {
    snapshot = BrickSnapshot(
      userProfile: snapshot.userProfile,
      habits: snapshot.habits,
      completions: snapshot.completions,
      widgetConfigs: snapshot.widgetConfigs,
      appSettings: snapshot.appSettings,
      supportPurchases: snapshot.supportPurchases,
      streakRestores: restores,
    );
  }
}

class _FakeCloudRepository implements BrickCloudRepository {
  _FakeCloudRepository({Map<String, BrickSnapshot>? snapshots})
    : snapshots = snapshots ?? const {};

  final Map<String, BrickSnapshot> snapshots;
  bool failLoads = false;
  BrickSnapshot? saved;

  @override
  Future<BrickSnapshot?> load(String userId) async {
    if (failLoads) throw StateError('Cloud read failed');
    return snapshots[userId];
  }

  @override
  Future<void> save(BrickSnapshot snapshot) async {
    saved = snapshot;
  }
}
