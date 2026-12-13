import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../models/habit.dart';
import '../models/habit_completion.dart';
import '../models/streak_restore.dart';
import '../models/support_purchase.dart';
import '../models/user_profile.dart';
import '../models/widget_config.dart';
import '../repositories/cloud_brick_repository.dart';
import '../repositories/local_brick_repository.dart';
import '../services/auth_service.dart';
import '../services/brick_widget_service.dart';
import '../services/habit_progress_service.dart';
import '../services/habit_visuals.dart';
import '../services/notification_service.dart';

class BrickLimitReachedException implements Exception {
  const BrickLimitReachedException();

  @override
  String toString() => 'Brick limit reached';
}

class TestBrickSeedResult {
  const TestBrickSeedResult({
    required this.requested,
    required this.added,
    required this.totalPlaced,
    required this.capped,
  });

  final int requested;
  final int added;
  final int totalPlaced;
  final bool capped;
}

class BrickState extends ChangeNotifier {
  BrickState({
    required LocalBrickRepository repository,
    BrickCloudRepository? cloudRepository,
    BrickAuthService? authService,
    DateTime Function()? nowProvider,
  }) : _repository = repository,
       _cloudRepository = cloudRepository ?? FirestoreBrickCloudRepository(),
       _authService = authService ?? FirebaseBrickAuthService(),
       _nowProvider = nowProvider ?? DateTime.now;

  static const maxNonArchivedBricks = 6;
  static const coffeeProductId = 'buy_builder_a_coffee';
  static const completionEditWindowDays = 7;

  final LocalBrickRepository _repository;
  final BrickCloudRepository _cloudRepository;
  final BrickAuthService _authService;
  final DateTime Function() _nowProvider;

  bool _isLoaded = false;
  UserProfile? _userProfile;
  AppSettings _appSettings = const AppSettings();
  List<Habit> _habits = [];
  List<HabitCompletion> _completions = [];
  List<WidgetConfig> _widgetConfigs = [];
  List<SupportPurchase> _supportPurchases = [];
  List<StreakRestore> _streakRestores = [];
  String? _pendingMilestoneHabitId;
  Object? _cloudReadRequest;
  String? _cloudWriteUserId;

  bool get isLoaded => _isLoaded;
  UserProfile? get userProfile => _userProfile;
  AppSettings get appSettings => _appSettings;
  bool get isCloudConnected {
    final provider = _userProfile?.authProvider;
    return provider != null &&
        provider != AuthProvider.local &&
        !_appSettings.preferLocalSession;
  }

  bool get isGoogleConnected =>
      _userProfile?.authProvider == AuthProvider.google &&
      !_appSettings.preferLocalSession;
  bool get isAppleConnected =>
      _userProfile?.authProvider == AuthProvider.apple &&
      !_appSettings.preferLocalSession;
  bool get canResumeLocalSession =>
      _appSettings.showAuthOnLaunch &&
      _userProfile?.authProvider == AuthProvider.local;
  bool get shouldShowOnboarding => !_appSettings.onboardingComplete;
  bool get shouldShowIntro => !_appSettings.hasSeenIntro;
  List<Habit> get habits => List.unmodifiable(_habits);
  List<HabitCompletion> get completions => List.unmodifiable(_completions);
  List<WidgetConfig> get widgetConfigs => List.unmodifiable(_widgetConfigs);
  List<SupportPurchase> get supportPurchases =>
      List.unmodifiable(_supportPurchases);
  List<StreakRestore> get streakRestores => List.unmodifiable(_streakRestores);
  DateTime get now => _nowProvider();
  DateTime get today => HabitProgressService.dateOnly(_nowProvider());

  List<Habit> get activeHabits {
    final active = _habits
        .where((habit) => habit.status == HabitStatus.active)
        .toList();
    active.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return active;
  }

  List<Habit> get archivedHabits {
    final archived = _habits
        .where((habit) => habit.status == HabitStatus.archived)
        .toList();
    archived.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return archived;
  }

  List<Habit> get nonArchivedBricks {
    final bricks = _habits
        .where((habit) => habit.status != HabitStatus.archived)
        .toList();
    bricks.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return bricks;
  }

  int get nonArchivedBrickCount => nonArchivedBricks.length;
  bool get canCreateBrick => nonArchivedBrickCount < maxNonArchivedBricks;

  List<String> usedHabitColorKeys({String? excludingHabitId}) {
    return [
      for (final habit in nonArchivedBricks)
        if (habit.id != excludingHabitId) habit.colorKey,
    ];
  }

  List<String> availableHabitColorKeys({String? excludingHabitId}) {
    final used = usedHabitColorKeys(excludingHabitId: excludingHabitId).toSet();
    return [
      for (final key in HabitVisuals.habitColorKeys)
        if (!used.contains(key)) key,
    ];
  }

  List<Habit> get dueHabitsToday {
    return activeHabits
        .where((habit) => HabitProgressService.isDue(habit, today))
        .toList();
  }

  bool get hasActiveHabits => activeHabits.isNotEmpty;

  String get displayName {
    final name = _userProfile?.displayName?.trim();
    return name == null || name.isEmpty ? 'Builder' : name;
  }

  String get displayInitial {
    final name = displayName.trim();
    return name.isEmpty ? 'B' : name[0].toUpperCase();
  }

  String get profileIconKey =>
      _userProfile?.profileIconKey ?? HabitVisuals.defaultProfileIconKey;
  int get streakSaves => _userProfile?.streakSaves ?? 3;

  BuilderVoice get builderVoice => _appSettings.builderVoice;

  String? takePendingMilestoneHabitId() {
    final habitId = _pendingMilestoneHabitId;
    _pendingMilestoneHabitId = null;
    return habitId;
  }

  Future<void> load() async {
    await BrickWidgetService.initialize();
    final snapshot = await _repository.load();
    _userProfile = snapshot.userProfile ?? _createLocalProfile();
    _appSettings = snapshot.appSettings;
    final hadPausedHabits = snapshot.habits.any(
      (habit) => habit.status == HabitStatus.paused,
    );
    _habits = snapshot.habits
        .map(
          (habit) => habit.status == HabitStatus.paused
              ? habit.copyWith(status: HabitStatus.active)
              : habit,
        )
        .toList();
    _completions = snapshot.completions;
    _widgetConfigs = snapshot.widgetConfigs;
    _supportPurchases = snapshot.supportPurchases;
    _streakRestores = snapshot.streakRestores;
    _isLoaded = true;
    notifyListeners();

    if (!_appSettings.preferLocalSession) {
      AuthenticatedUser? authUser;
      try {
        authUser = await _authService.currentUser();
      } catch (_) {
        authUser = null;
      }
      if (authUser != null && !_appSettings.preferLocalSession) {
        await _adoptAuthenticatedUser(authUser);
      }
    }

    if (snapshot.userProfile == null) {
      await _repository.saveProfile(_userProfile!);
    }
    if (hadPausedHabits) {
      await _repository.saveHabits(_habits);
    }

    await handleWidgetUri(
      await BrickWidgetService.initiallyLaunchedFromWidget(),
    );
    notifyListeners();
    await _syncWidgets();
    await _syncNotifications();
    notifyListeners();
  }

  Future<void> refreshFromLocalStorage() async {
    if (!_isLoaded) return;
    final snapshot = await _repository.reload();
    _userProfile =
        snapshot.userProfile ?? _userProfile ?? _createLocalProfile();
    _appSettings = snapshot.appSettings;
    _habits = snapshot.habits
        .map(
          (habit) => habit.status == HabitStatus.paused
              ? habit.copyWith(status: HabitStatus.active)
              : habit,
        )
        .toList();
    _completions = snapshot.completions;
    _widgetConfigs = snapshot.widgetConfigs;
    _supportPurchases = snapshot.supportPurchases;
    _streakRestores = snapshot.streakRestores;
    notifyListeners();
    await _saveCloudIfAuthenticated();
    await _syncWidgets();
    await _syncNotifications();
    notifyListeners();
  }

  Future<void> continueWithLocalProfile() async {
    final wasCloudProfile =
        _userProfile?.authProvider != null &&
        _userProfile?.authProvider != AuthProvider.local &&
        !_appSettings.preferLocalSession;
    if (wasCloudProfile) {
      try {
        await _authService.signOut();
      } catch (_) {
        // Local entry should still work if the platform auth sign-out fails.
      }
    }
    _clearCloudAccess();

    if (wasCloudProfile || _userProfile == null) {
      _userProfile = _createLocalProfile();
    } else {
      final now = _nowProvider();
      _userProfile = _userProfile!.copyWith(
        authProvider: AuthProvider.local,
        updatedAt: now,
        clearEmail: true,
        clearPhotoUrl: true,
      );
    }

    if (wasCloudProfile) {
      _appSettings = const AppSettings(preferLocalSession: true);
      _habits = [];
      _completions = [];
      _widgetConfigs = [];
      _supportPurchases = [];
      _streakRestores = [];
    } else {
      _appSettings = _appSettings.copyWith(
        preferLocalSession: true,
        showAuthOnLaunch: false,
      );
      _migrateOwnedRecords(_userProfile!.id);
    }

    await _saveOwnedRecords();
    notifyListeners();
  }

  Future<void> completeOnboarding({
    required String displayName,
    required TimeFormatPreference timeFormat,
    BuilderVoice? builderVoice,
  }) async {
    final now = _nowProvider();
    final user = (_userProfile ?? _createLocalProfile()).copyWith(
      displayName: _normalizedDisplayName(displayName),
      updatedAt: now,
    );
    _userProfile = user;
    _appSettings = _appSettings.copyWith(
      timeFormat: timeFormat,
      builderVoice: builderVoice,
      onboardingComplete: true,
    );
    await _repository.saveProfile(user);
    await _repository.saveSettings(_appSettings);
    await _saveCloudIfAuthenticated();
    notifyListeners();
  }

  Future<void> markIntroSeen() async {
    _appSettings = _appSettings.copyWith(hasSeenIntro: true);
    await _repository.saveSettings(_appSettings);
    await _saveCloudIfAuthenticated();
    notifyListeners();
  }

  Future<AuthResult> signInWithGoogle() =>
      _signIn(_authService.signInWithGoogle);

  Future<AuthResult> signInWithApple() => _signIn(_authService.signInWithApple);

  Future<AuthResult> _signIn(Future<AuthResult> Function() authenticate) async {
    final result = await authenticate();
    final user = result.user;
    if (result.status != AuthResultStatus.success || user == null) {
      return result;
    }
    if (!await _adoptAuthenticatedUser(user)) {
      return const AuthResult.error(
        'Could not load your Brick account. Check your connection and try again.',
      );
    }
    notifyListeners();
    return result;
  }

  Future<void> signOut() async {
    final now = _nowProvider();
    final current = _userProfile ?? _createLocalProfile();
    final wasCloudProfile =
        current.authProvider != AuthProvider.local &&
        !_appSettings.preferLocalSession;
    if (wasCloudProfile) {
      await _authService.signOut();
    }
    _clearCloudAccess();
    final localId = wasCloudProfile
        ? 'local_${now.microsecondsSinceEpoch}'
        : current.id;
    final local = current.copyWith(
      id: localId,
      authProvider: AuthProvider.local,
      updatedAt: now,
      clearEmail: true,
      clearPhotoUrl: true,
    );
    _userProfile = local;
    _appSettings = _appSettings.copyWith(
      preferLocalSession: true,
      showAuthOnLaunch: true,
    );
    if (wasCloudProfile) {
      _migrateOwnedRecords(localId);
    }
    await _repository.saveSettings(_appSettings);
    await _saveOwnedRecords();
    notifyListeners();
  }

  Future<void> startNewLocalAccount() async {
    if (_userProfile?.authProvider != null &&
        _userProfile?.authProvider != AuthProvider.local) {
      try {
        await _authService.signOut();
      } catch (_) {
        // Starting fresh should still work if platform auth sign-out fails.
      }
    }
    _clearCloudAccess();
    _userProfile = _createLocalProfile();
    _appSettings = const AppSettings(preferLocalSession: true);
    _habits = [];
    _completions = [];
    _widgetConfigs = [];
    _supportPurchases = [];
    _streakRestores = [];
    await _saveOwnedRecords();
    notifyListeners();
  }

  Future<void> updateProfileIcon(String iconKey) async {
    final now = _nowProvider();
    final user = (_userProfile ?? _createLocalProfile()).copyWith(
      profileIconKey: iconKey,
      updatedAt: now,
    );
    _userProfile = user;
    await _repository.saveProfile(user);
    await _saveCloudIfAuthenticated();
    notifyListeners();
  }

  Future<void> updateDisplayName(String displayName) async {
    final normalized = _normalizedDisplayName(displayName);
    if (normalized == null) return;
    final now = _nowProvider();
    final user = (_userProfile ?? _createLocalProfile()).copyWith(
      displayName: normalized,
      updatedAt: now,
    );
    _userProfile = user;
    await _repository.saveProfile(user);
    await _saveCloudIfAuthenticated();
    notifyListeners();
  }

  Habit? habitById(String? id) {
    if (id == null) return activeHabits.isEmpty ? null : activeHabits.first;
    for (final habit in _habits) {
      if (habit.id == id) return habit;
    }
    return null;
  }

  HabitStats statsFor(Habit habit) {
    return HabitProgressService.statsFor(
      habit,
      _completions,
      today,
      _streakRestores,
    );
  }

  WeekSummary weekSummary() {
    return HabitProgressService.weekSummary(
      activeHabits,
      _completions,
      today,
      _streakRestores,
    );
  }

  List<CalendarDay> calendarDaysFor(Habit habit, DateTime visibleMonth) {
    return HabitProgressService.calendarDaysFor(
      habit,
      _completions,
      visibleMonth,
      today,
      _streakRestores,
    );
  }

  bool isCompletedToday(String habitId) {
    return HabitProgressService.isCompleted(habitId, today, _completions);
  }

  bool isCompletedOn(String habitId, DateTime date) {
    return HabitProgressService.isCompleted(habitId, date, _completions);
  }

  bool canEditCompletionOn(Habit habit, DateTime date) {
    final day = HabitProgressService.dateOnly(date);
    final oldestEditableDay = today.subtract(
      const Duration(days: completionEditWindowDays),
    );
    return habit.status == HabitStatus.active &&
        !day.isAfter(today) &&
        !day.isBefore(oldestEditableDay) &&
        HabitProgressService.isDue(habit, day);
  }

  DateTime? unresolvedStreakBreakFor(Habit habit) {
    return HabitProgressService.unresolvedStreakBreakDate(
      habit,
      _completions,
      _streakRestores,
      today,
    );
  }

  Future<Habit> createHabit({
    required String actionText,
    required String identityText,
    required HabitFrequency frequency,
    required int weeklyDueWeekday,
    required bool reminderEnabled,
    required TimeOfDay reminderTime,
    required bool smartReminderEnabled,
    List<int>? selectedWeekdays,
    List<TimeOfDay>? reminderTimes,
    String? iconKey,
    String? colorKey,
  }) async {
    if (!canCreateBrick) {
      throw const BrickLimitReachedException();
    }

    final now = _nowProvider();
    final user = _userProfile ?? _createLocalProfile();
    _userProfile = user;
    final habit = Habit(
      id: _nextHabitId(now),
      userId: user.id,
      actionText: _normalizedHabitText(actionText),
      identityText: _normalizedHabitText(identityText),
      frequency: frequency,
      weeklyDueWeekday: weeklyDueWeekday,
      reminderEnabled: reminderEnabled,
      reminderTime: reminderTime,
      smartReminderEnabled: smartReminderEnabled,
      streakGraceDays: 7,
      selectedWeekdays: _weekdaysForFrequency(
        frequency,
        weeklyDueWeekday,
        selectedWeekdays,
      ),
      reminderTimes: _reminderTimesFor(reminderTime, reminderTimes),
      iconKey: iconKey ?? HabitVisuals.iconKeyForAction(actionText),
      colorKey: _uniqueHabitColorKey(colorKey),
      sortOrder: _nextSortOrder(),
      status: HabitStatus.active,
      createdAt: now,
      updatedAt: now,
    );

    _habits = [..._habits, habit];
    await _repository.saveProfile(user);
    await _repository.saveHabits(_habits);
    await _saveCloudIfAuthenticated();
    await _syncWidgets();
    await _syncNotifications();
    notifyListeners();
    return habit;
  }

  Future<void> updateHabit(
    String id, {
    required String actionText,
    required String identityText,
    required HabitFrequency frequency,
    required int weeklyDueWeekday,
    required bool reminderEnabled,
    required TimeOfDay reminderTime,
    required bool smartReminderEnabled,
    List<int>? selectedWeekdays,
    List<TimeOfDay>? reminderTimes,
    String? iconKey,
    String? colorKey,
  }) async {
    final index = _habits.indexWhere((habit) => habit.id == id);
    if (index == -1) return;

    final updated = _habits[index].copyWith(
      actionText: _normalizedHabitText(actionText),
      identityText: _normalizedHabitText(identityText),
      frequency: frequency,
      weeklyDueWeekday: weeklyDueWeekday,
      reminderEnabled: reminderEnabled,
      reminderTime: reminderTime,
      smartReminderEnabled: smartReminderEnabled,
      selectedWeekdays: _weekdaysForFrequency(
        frequency,
        weeklyDueWeekday,
        selectedWeekdays,
      ),
      reminderTimes: _reminderTimesFor(reminderTime, reminderTimes),
      iconKey: iconKey ?? HabitVisuals.iconKeyForAction(actionText),
      colorKey: _uniqueHabitColorKey(colorKey, excludingHabitId: id),
      updatedAt: _nowProvider(),
    );

    _habits = [..._habits]..[index] = updated;
    await _repository.saveHabits(_habits);
    await _saveCloudIfAuthenticated();
    await _syncWidgets();
    await _syncNotifications();
    notifyListeners();
  }

  Future<void> setHabitStatus(String id, HabitStatus status) async {
    final index = _habits.indexWhere((habit) => habit.id == id);
    if (index == -1) return;
    final habit = _habits[index];
    _habits = [..._habits]
      ..[index] = habit.copyWith(
        status: status,
        colorKey: status == HabitStatus.archived
            ? habit.colorKey
            : _uniqueHabitColorKey(habit.colorKey, excludingHabitId: habit.id),
        updatedAt: _nowProvider(),
      );
    await _repository.saveHabits(_habits);
    await _saveCloudIfAuthenticated();
    await _syncWidgets();
    await _syncNotifications();
    notifyListeners();
  }

  Future<void> archiveHabit(String id) {
    return setHabitStatus(id, HabitStatus.archived);
  }

  Future<void> restoreArchivedHabit(String id) async {
    if (!canCreateBrick) {
      throw const BrickLimitReachedException();
    }
    await setHabitStatus(id, HabitStatus.active);
  }

  Future<void> deleteHabit(String id) async {
    final habitExists = _habits.any((habit) => habit.id == id);
    if (!habitExists) return;
    _habits = [
      for (final habit in _habits)
        if (habit.id != id) habit,
    ];
    _completions = [
      for (final completion in _completions)
        if (completion.habitId != id) completion,
    ];
    _widgetConfigs = [
      for (final config in _widgetConfigs)
        if (config.habitId != id) config,
    ];
    _streakRestores = [
      for (final restore in _streakRestores)
        if (restore.habitId != id) restore,
    ];
    await _repository.saveHabits(_habits);
    await _repository.saveCompletions(_completions);
    await _repository.saveWidgetConfigs(_widgetConfigs);
    await _repository.saveStreakRestores(_streakRestores);
    await _saveCloudIfAuthenticated();
    await _syncWidgets();
    await _syncNotifications();
    notifyListeners();
  }

  Future<void> toggleTodayCompletion(String habitId) async {
    await _toggleCompletionOn(habitId, today);
  }

  Future<bool> toggleCompletionOn(String habitId, DateTime date) async {
    final habit = habitById(habitId);
    final day = HabitProgressService.dateOnly(date);
    if (habit == null || !canEditCompletionOn(habit, day)) return false;
    await _toggleCompletionOn(habitId, day);
    return true;
  }

  Future<void> _toggleCompletionOn(String habitId, DateTime date) async {
    final user = _userProfile ?? _createLocalProfile();
    _userProfile = user;
    final day = HabitProgressService.dateOnly(date);
    final key = HabitProgressService.localDateKey(day);
    final existingIndex = _completions.indexWhere(
      (completion) =>
          completion.habitId == habitId && completion.localDate == key,
    );

    if (existingIndex == -1) {
      final now = _nowProvider();
      _completions = [
        ..._completions,
        HabitCompletion(
          id: 'completion_${habitId}_$key',
          userId: user.id,
          habitId: habitId,
          localDate: key,
          status: CompletionStatus.completed,
          completedAt: now,
          createdAt: now,
        ),
      ];
    } else {
      _completions = [..._completions]..removeAt(existingIndex);
    }

    await _repository.saveProfile(user);
    await _repository.saveCompletions(_completions);
    await _saveCloudIfAuthenticated();
    await _syncWidgets();
    await _syncNotifications();
    notifyListeners();
  }

  Future<void> completeToday(String habitId) async {
    if (isCompletedToday(habitId)) return;
    await toggleTodayCompletion(habitId);
  }

  Future<HabitStats?> placeToday(String habitId) async {
    final habit = habitById(habitId);
    if (habit == null || isCompletedToday(habitId)) return null;
    await toggleTodayCompletion(habitId);
    return statsFor(habit);
  }

  Future<TestBrickSeedResult> addTestBricks(
    String habitId,
    int requestedCount,
  ) async {
    final habitIndex = _habits.indexWhere((habit) => habit.id == habitId);
    if (habitIndex == -1) {
      return const TestBrickSeedResult(
        requested: 0,
        added: 0,
        totalPlaced: 0,
        capped: false,
      );
    }

    final habit = _habits[habitIndex];
    final requested = requestedCount.clamp(0, 1000).toInt();
    final currentTotal = HabitProgressService.totalPlaced(habit, _completions);
    final targetTotal = (currentTotal + requested).clamp(0, 1000).toInt();
    final needed = targetTotal - currentTotal;
    if (needed <= 0) {
      return TestBrickSeedResult(
        requested: requested,
        added: 0,
        totalPlaced: currentTotal,
        capped: requestedCount > 0 && currentTotal >= 1000,
      );
    }

    final now = _nowProvider();
    final user = _userProfile ?? _createLocalProfile();
    _userProfile = user;
    final existingCompletedKeys = {
      for (final completion in _completions)
        if (completion.habitId == habitId &&
            completion.status == CompletionStatus.completed)
          completion.localDate,
    };
    final additions = <HabitCompletion>[];
    final addedKeys = <String>{};
    DateTime? earliestAdded;
    var date = today;
    var guard = 0;

    while (additions.length < needed && guard < 20000) {
      if (_isScheduledForHabit(habit, date)) {
        final key = HabitProgressService.localDateKey(date);
        if (!existingCompletedKeys.contains(key)) {
          existingCompletedKeys.add(key);
          addedKeys.add(key);
          earliestAdded = earliestAdded == null || date.isBefore(earliestAdded)
              ? date
              : earliestAdded;
          additions.add(
            HabitCompletion(
              id: 'test_completion_${habitId}_$key',
              userId: user.id,
              habitId: habitId,
              localDate: key,
              status: CompletionStatus.completed,
              completedAt: now,
              createdAt: now,
            ),
          );
        }
      }
      date = date.subtract(const Duration(days: 1));
      guard += 1;
    }

    if (additions.isEmpty) {
      return TestBrickSeedResult(
        requested: requested,
        added: 0,
        totalPlaced: currentTotal,
        capped: false,
      );
    }

    _completions = [
      for (final completion in _completions)
        if (!(completion.habitId == habitId &&
            addedKeys.contains(completion.localDate)))
          completion,
      ...additions,
    ];

    final earliest = earliestAdded;
    if (earliest != null &&
        earliest.isBefore(HabitProgressService.dateOnly(habit.createdAt))) {
      _habits = [..._habits]
        ..[habitIndex] = habit.copyWith(
          createdAt: earliest,
          updatedAt: now,
          userId: user.id,
        );
    }

    await _repository.saveProfile(user);
    await _repository.saveHabits(_habits);
    await _repository.saveCompletions(_completions);
    await _saveCloudIfAuthenticated();
    await _syncWidgets();
    await _syncNotifications();
    notifyListeners();

    return TestBrickSeedResult(
      requested: requested,
      added: additions.length,
      totalPlaced: HabitProgressService.totalPlaced(
        _habits[habitIndex],
        _completions,
      ),
      capped: requestedCount > additions.length,
    );
  }

  Future<int> clearBrickCompletions(String habitId) async {
    final removed = _completions
        .where((completion) => completion.habitId == habitId)
        .length;
    if (removed == 0) return 0;

    _completions = [
      for (final completion in _completions)
        if (completion.habitId != habitId) completion,
    ];
    _streakRestores = [
      for (final restore in _streakRestores)
        if (restore.habitId != habitId) restore,
    ];

    await _repository.saveCompletions(_completions);
    await _repository.saveStreakRestores(_streakRestores);
    await _saveCloudIfAuthenticated();
    await _syncWidgets();
    await _syncNotifications();
    notifyListeners();
    return removed;
  }

  Future<void> handleWidgetUri(Uri? uri) async {
    if (uri == null) return;
    final habitId = uri.queryParameters['habitId'];
    final shouldShowMilestone =
        uri.scheme == 'brick' &&
        (uri.host == 'milestone' ||
            uri.path == '/milestone' ||
            uri.pathSegments.contains('milestone'));
    if (shouldShowMilestone && habitId != null && habitId.isNotEmpty) {
      _pendingMilestoneHabitId = habitId;
      notifyListeners();
      return;
    }

    final shouldComplete =
        uri.scheme == 'brick' &&
        (uri.host == 'complete' ||
            uri.path == '/complete' ||
            uri.pathSegments.contains('complete'));
    if (!shouldComplete || habitId == null || habitId.isEmpty) return;
    final config = _widgetConfigs
        .where((item) => item.habitId == habitId)
        .cast<WidgetConfig?>()
        .firstWhere((_) => true, orElse: () => null);
    if (config != null && !config.tapToComplete) return;
    final wasCompleted = isCompletedToday(habitId);
    await completeToday(habitId);
    if (!wasCompleted) {
      _pendingMilestoneHabitId = habitId;
    }
    notifyListeners();
  }

  Future<WidgetConfig> saveWidgetConfig({
    required String habitId,
    required WidgetSize size,
    required bool tapToComplete,
    WidgetType type = WidgetType.singleBrick,
  }) async {
    final now = _nowProvider();
    final user = _userProfile ?? _createLocalProfile();
    _userProfile = user;
    final existingIndex = _widgetConfigs.indexWhere(
      (config) => config.size == size,
    );

    final config = existingIndex == -1
        ? WidgetConfig(
            id: 'widget_${now.microsecondsSinceEpoch}',
            userId: user.id,
            habitId: habitId,
            size: size,
            tapToComplete: tapToComplete,
            type: type,
            createdAt: now,
            updatedAt: now,
          )
        : _widgetConfigs[existingIndex].copyWith(
            userId: user.id,
            habitId: habitId,
            size: size,
            tapToComplete: tapToComplete,
            type: type,
            updatedAt: now,
          );

    _widgetConfigs = [..._widgetConfigs];
    if (existingIndex != -1) {
      _widgetConfigs.removeAt(existingIndex);
    }
    _widgetConfigs.add(config);

    await _repository.saveProfile(user);
    await _repository.saveWidgetConfigs(_widgetConfigs);
    await _saveCloudIfAuthenticated();
    await _syncWidgets();
    notifyListeners();
    return config;
  }

  Future<WidgetPinRequestResult> requestNativeWidgetPin({
    WidgetSize size = WidgetSize.medium,
  }) {
    return BrickWidgetService.requestPin(size: size);
  }

  Future<void> updateTimeFormat(TimeFormatPreference format) async {
    _appSettings = _appSettings.copyWith(timeFormat: format);
    await _repository.saveSettings(_appSettings);
    await _saveCloudIfAuthenticated();
    notifyListeners();
  }

  Future<void> updateBuilderVoice(BuilderVoice voice) async {
    _appSettings = _appSettings.copyWith(builderVoice: voice);
    await _repository.saveSettings(_appSettings);
    await _saveCloudIfAuthenticated();
    await _syncNotifications();
    notifyListeners();
  }

  Future<void> updateNotificationsEnabled(bool enabled) async {
    _appSettings = _appSettings.copyWith(notificationsEnabled: enabled);
    await _repository.saveSettings(_appSettings);
    await _saveCloudIfAuthenticated();
    await _syncNotifications();
    notifyListeners();
  }

  Future<BrickNotificationPermissionStatus> notificationPermissionStatus() {
    return NotificationService.instance.permissionStatus();
  }

  Future<bool> requestNotificationPermission() {
    return NotificationService.instance.requestPermission();
  }

  Future<BrickExactTimingStatus> exactNotificationTimingStatus() {
    return NotificationService.instance.exactTimingStatus();
  }

  Future<bool> requestExactNotificationTimingPermission() {
    return NotificationService.instance.requestExactTimingPermission();
  }

  Future<bool> sendTestNotification() {
    return NotificationService.instance.sendTestNotification();
  }

  Future<int> pendingNotificationCount() {
    return NotificationService.instance.pendingNotificationCount();
  }

  String? get notificationError => NotificationService.instance.lastError;

  Future<void> updateFounderDisplay({
    required FounderDisplayPreference preference,
    String? nickname,
  }) async {
    _appSettings = _appSettings.copyWith(
      founderDisplayPreference: preference,
      founderNickname: nickname?.trim().isEmpty ?? true
          ? null
          : nickname!.trim(),
    );
    await _repository.saveSettings(_appSettings);
    await _saveCloudIfAuthenticated();
    notifyListeners();
  }

  Future<SupportPurchase> buyCoffee() async {
    final now = _nowProvider();
    final user = _userProfile ?? _createLocalProfile();
    final purchase = SupportPurchase(
      id: 'purchase_${now.microsecondsSinceEpoch}',
      productId: coffeeProductId,
      status: SupportPurchaseStatus.simulated,
      grantsRestore: true,
      createdAt: now,
    );
    _userProfile = user.copyWith(
      streakSaves: user.streakSaves + 1,
      updatedAt: now,
    );
    _supportPurchases = [..._supportPurchases, purchase];
    await _repository.saveProfile(_userProfile!);
    await _repository.saveSupportPurchases(_supportPurchases);
    await _saveCloudIfAuthenticated();
    notifyListeners();
    return purchase;
  }

  Future<bool> useStreakSave(String habitId, DateTime breakDate) {
    return _consumeStreakSave(
      habitId: habitId,
      breakDate: breakDate,
      source: StreakRestoreSource.streakSave,
    );
  }

  Future<void> buyCoffeeAndRestore(String habitId, DateTime breakDate) async {
    final purchase = await buyCoffee();
    await _consumeStreakSave(
      habitId: habitId,
      breakDate: breakDate,
      source: StreakRestoreSource.purchase,
      supportPurchaseId: purchase.id,
    );
  }

  Future<bool> _consumeStreakSave({
    required String habitId,
    required DateTime breakDate,
    required StreakRestoreSource source,
    String? supportPurchaseId,
  }) async {
    final missedDate = HabitProgressService.localDateKey(breakDate);
    final alreadyRestored = _streakRestores.any(
      (restore) =>
          restore.habitId == habitId &&
          restore.restoredMissedDate == missedDate,
    );
    if (alreadyRestored) return true;

    final habit = habitById(habitId);
    final unresolved = habit == null ? null : unresolvedStreakBreakFor(habit);
    if (unresolved == null ||
        HabitProgressService.localDateKey(unresolved) != missedDate) {
      return false;
    }
    final user = _userProfile ?? _createLocalProfile();
    if (user.streakSaves <= 0) return false;

    final now = _nowProvider();
    final restore = StreakRestore(
      id: 'restore_${now.microsecondsSinceEpoch}',
      habitId: habitId,
      restoredMissedDate: missedDate,
      restoredAt: now,
      source: source,
      supportPurchaseId: supportPurchaseId,
    );
    _userProfile = user.copyWith(
      streakSaves: user.streakSaves - 1,
      updatedAt: now,
    );
    _streakRestores = [..._streakRestores, restore];
    await _repository.saveProfile(_userProfile!);
    await _repository.saveStreakRestores(_streakRestores);
    await _saveCloudIfAuthenticated();
    await _syncWidgets();
    await _syncNotifications();
    notifyListeners();
    return true;
  }

  Future<void> startNewStreak(String habitId, DateTime breakDate) async {
    final index = _habits.indexWhere((habit) => habit.id == habitId);
    if (index == -1) return;
    _habits = [..._habits]
      ..[index] = _habits[index].copyWith(
        lastResolvedStreakBreakDate: HabitProgressService.localDateKey(
          breakDate,
        ),
        updatedAt: _nowProvider(),
      );
    await _repository.saveHabits(_habits);
    await _saveCloudIfAuthenticated();
    await _syncWidgets();
    await _syncNotifications();
    notifyListeners();
  }

  String formatTime(BuildContext context, TimeOfDay time) {
    switch (_appSettings.timeFormat) {
      case TimeFormatPreference.amPm:
        return time.format(context);
      case TimeFormatPreference.twentyFourHour:
        final hour = time.hour.toString().padLeft(2, '0');
        final minute = time.minute.toString().padLeft(2, '0');
        return '$hour:$minute';
    }
  }

  Future<bool> _adoptAuthenticatedUser(AuthenticatedUser authUser) async {
    final request = Object();
    _cloudReadRequest = request;
    _cloudWriteUserId = null;
    final BrickSnapshot? cloudSnapshot;
    try {
      cloudSnapshot = await _cloudRepository.load(authUser.id);
    } catch (_) {
      // Keep the local session and wait for a successful read before syncing.
      return false;
    }
    if (!identical(_cloudReadRequest, request)) return false;

    final now = _nowProvider();
    final current = _userProfile ?? _createLocalProfile();
    final authDisplayName = _normalizedDisplayName(authUser.displayName);

    if (cloudSnapshot != null) {
      final cloudProfile = cloudSnapshot.userProfile ?? current;
      final cloudDisplayName = _normalizedDisplayName(cloudProfile.displayName);
      final currentDisplayName = _normalizedDisplayName(current.displayName);
      final isSameLocalAccount =
          current.id == authUser.id &&
          current.authProvider == authUser.provider;
      final storedDisplayName =
          isSameLocalAccount &&
              current.updatedAt.isAfter(cloudProfile.updatedAt)
          ? currentDisplayName ?? cloudDisplayName
          : cloudDisplayName ?? currentDisplayName;
      _userProfile = cloudProfile.copyWith(
        id: authUser.id,
        displayName: storedDisplayName ?? authDisplayName,
        email: authUser.email,
        photoUrl: authUser.photoUrl,
        authProvider: authUser.provider,
        updatedAt: now,
      );
      _appSettings = cloudSnapshot.appSettings.copyWith(
        preferLocalSession: false,
        showAuthOnLaunch: false,
      );
      _habits = cloudSnapshot.habits;
      _completions = _mergeCompletions(
        cloudSnapshot.completions,
        _completions,
        _habits,
      );
      _widgetConfigs = cloudSnapshot.widgetConfigs;
      _supportPurchases = cloudSnapshot.supportPurchases;
      _streakRestores = cloudSnapshot.streakRestores;
    } else if (current.authProvider == authUser.provider &&
        current.id == authUser.id) {
      final currentDisplayName = _normalizedDisplayName(current.displayName);
      _userProfile = current.copyWith(
        displayName: currentDisplayName ?? authDisplayName,
        email: authUser.email,
        photoUrl: authUser.photoUrl,
        authProvider: authUser.provider,
        updatedAt: now,
      );
      _appSettings = _appSettings.copyWith(
        preferLocalSession: false,
        showAuthOnLaunch: false,
      );
    } else {
      _userProfile = UserProfile(
        id: authUser.id,
        displayName: authDisplayName,
        email: authUser.email,
        photoUrl: authUser.photoUrl,
        authProvider: authUser.provider,
        profileIconKey: current.profileIconKey,
        createdAt: now,
        updatedAt: now,
      );
      _appSettings = const AppSettings(preferLocalSession: false);
      _habits = [];
      _completions = [];
      _widgetConfigs = [];
      _supportPurchases = [];
      _streakRestores = [];
    }
    _migrateOwnedRecords(authUser.id);
    _cloudWriteUserId = authUser.id;
    await _saveOwnedRecords();
    return true;
  }

  void _clearCloudAccess() {
    _cloudReadRequest = null;
    _cloudWriteUserId = null;
  }

  void _migrateOwnedRecords(String userId) {
    _habits = [for (final habit in _habits) habit.copyWith(userId: userId)];
    _completions = [
      for (final completion in _completions)
        completion.copyWith(userId: userId),
    ];
    _widgetConfigs = [
      for (final config in _widgetConfigs) config.copyWith(userId: userId),
    ];
  }

  List<HabitCompletion> _mergeCompletions(
    List<HabitCompletion> cloudCompletions,
    List<HabitCompletion> localCompletions,
    List<Habit> cloudHabits,
  ) {
    final habitIds = {for (final habit in cloudHabits) habit.id};
    final byKey = <String, HabitCompletion>{
      for (final completion in cloudCompletions)
        '${completion.habitId}:${completion.localDate}': completion,
    };
    for (final completion in localCompletions) {
      if (!habitIds.contains(completion.habitId)) continue;
      byKey.putIfAbsent(
        '${completion.habitId}:${completion.localDate}',
        () => completion,
      );
    }
    return byKey.values.toList()
      ..sort((a, b) => a.localDate.compareTo(b.localDate));
  }

  Future<void> _saveOwnedRecords() async {
    final user = _userProfile;
    if (user != null) {
      await _repository.saveProfile(user);
    }
    await _repository.saveHabits(_habits);
    await _repository.saveCompletions(_completions);
    await _repository.saveWidgetConfigs(_widgetConfigs);
    await _repository.saveSettings(_appSettings);
    await _repository.saveSupportPurchases(_supportPurchases);
    await _repository.saveStreakRestores(_streakRestores);
    await _saveCloudIfAuthenticated();
    await _syncWidgets();
    await _syncNotifications();
  }

  Future<void> _saveCloudIfAuthenticated() async {
    final user = _userProfile;
    if (user == null || !isCloudConnected || user.id != _cloudWriteUserId) {
      return;
    }
    try {
      await _cloudRepository.save(
        BrickSnapshot(
          userProfile: user,
          habits: _habits,
          completions: _completions,
          widgetConfigs: _widgetConfigs,
          appSettings: _appSettings.copyWith(
            preferLocalSession: false,
            showAuthOnLaunch: false,
          ),
          supportPurchases: _supportPurchases,
          streakRestores: _streakRestores,
        ),
      );
    } catch (_) {
      // Cloud sync is best-effort; local state remains the source of truth
      // until the next successful sync.
    }
  }

  String? _normalizedDisplayName(String? value) {
    if (value == null) return null;
    final normalized = _limitText(value, UserProfile.displayNameMaxLength);
    return normalized.isEmpty ? null : normalized;
  }

  String _normalizedHabitText(String value) {
    return _limitText(value, Habit.textMaxLength);
  }

  String _limitText(String value, int maxLength) {
    final normalized = value.trim();
    final codePoints = normalized.runes.toList(growable: false);
    if (codePoints.length <= maxLength) return normalized;
    return String.fromCharCodes(codePoints.take(maxLength)).trimRight();
  }

  UserProfile _createLocalProfile() {
    final now = _nowProvider();
    return UserProfile(
      id: 'local_${now.microsecondsSinceEpoch}',
      authProvider: AuthProvider.local,
      createdAt: now,
      updatedAt: now,
    );
  }

  String _nextHabitId(DateTime now) {
    return 'habit_${now.microsecondsSinceEpoch}_${_habits.length + 1}';
  }

  int _nextSortOrder() {
    if (_habits.isEmpty) return 1;
    return _habits
            .map((habit) => habit.sortOrder)
            .reduce((max, value) => value > max ? value : max) +
        1;
  }

  String _uniqueHabitColorKey(
    String? preferredKey, {
    String? excludingHabitId,
  }) {
    return HabitVisuals.firstAvailableColorKey(
      preferredKey: preferredKey,
      usedKeys: usedHabitColorKeys(excludingHabitId: excludingHabitId),
    );
  }

  List<int> _weekdaysForFrequency(
    HabitFrequency frequency,
    int weeklyDueWeekday,
    List<int>? selectedWeekdays,
  ) {
    final explicit =
        selectedWeekdays
            ?.where((day) => day >= DateTime.monday && day <= DateTime.sunday)
            .toSet()
            .toList()
          ?..sort();
    if (frequency == HabitFrequency.custom &&
        explicit != null &&
        explicit.isNotEmpty) {
      return explicit;
    }
    switch (frequency) {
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
        return [weeklyDueWeekday];
      case HabitFrequency.custom:
        return explicit == null || explicit.isEmpty
            ? [weeklyDueWeekday]
            : explicit;
    }
  }

  bool _isScheduledForHabit(Habit habit, DateTime date) {
    final normalized = HabitProgressService.dateOnly(date);
    switch (habit.frequency) {
      case HabitFrequency.daily:
        return true;
      case HabitFrequency.weekdays:
        return normalized.weekday >= DateTime.monday &&
            normalized.weekday <= DateTime.friday;
      case HabitFrequency.weekly:
        return normalized.weekday == habit.weeklyDueWeekday;
      case HabitFrequency.custom:
        return habit.selectedWeekdays.isEmpty
            ? normalized.weekday == habit.weeklyDueWeekday
            : habit.selectedWeekdays.contains(normalized.weekday);
    }
  }

  List<TimeOfDay> _reminderTimesFor(
    TimeOfDay reminderTime,
    List<TimeOfDay>? reminderTimes,
  ) {
    final times = reminderTimes == null || reminderTimes.isEmpty
        ? [reminderTime]
        : reminderTimes;
    final seen = <String>{};
    final result = <TimeOfDay>[];
    for (final time in times) {
      final key =
          '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
      if (seen.add(key)) result.add(time);
    }
    result.sort((a, b) {
      final hour = a.hour.compareTo(b.hour);
      return hour == 0 ? a.minute.compareTo(b.minute) : hour;
    });
    return result;
  }

  Future<void> _syncWidgets() {
    return BrickWidgetService.sync(
      habits: _habits,
      configs: _widgetConfigs,
      completions: _completions,
      restores: _streakRestores,
      today: today,
    );
  }

  Future<void> _syncNotifications() {
    return NotificationService.instance.syncHabitReminders(
      settings: _appSettings,
      habits: _habits,
      completions: _completions,
      now: _nowProvider(),
    );
  }
}
