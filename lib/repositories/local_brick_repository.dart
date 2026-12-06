import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/habit.dart';
import '../models/habit_completion.dart';
import '../models/streak_restore.dart';
import '../models/support_purchase.dart';
import '../models/user_profile.dart';
import '../models/widget_config.dart';

class BrickSnapshot {
  const BrickSnapshot({
    required this.userProfile,
    required this.habits,
    required this.completions,
    required this.widgetConfigs,
    required this.appSettings,
    required this.supportPurchases,
    required this.streakRestores,
  });

  final UserProfile? userProfile;
  final List<Habit> habits;
  final List<HabitCompletion> completions;
  final List<WidgetConfig> widgetConfigs;
  final AppSettings appSettings;
  final List<SupportPurchase> supportPurchases;
  final List<StreakRestore> streakRestores;
}

class LocalBrickRepository {
  LocalBrickRepository({SharedPreferences? preferences})
    : _preferences = preferences;

  static const _profileKey = 'brick.userProfile';
  static const _habitsKey = 'brick.habits';
  static const _completionsKey = 'brick.completions';
  static const _widgetConfigsKey = 'brick.widgetConfigs';
  static const _settingsKey = 'brick.appSettings';
  static const _supportPurchasesKey = 'brick.supportPurchases';
  static const _streakRestoresKey = 'brick.streakRestores';

  SharedPreferences? _preferences;

  Future<SharedPreferences> get _prefs async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  Future<BrickSnapshot> load() async {
    final prefs = await _prefs;
    return _readSnapshot(prefs);
  }

  Future<BrickSnapshot> reload() async {
    final prefs = await _prefs;
    await prefs.reload();
    return _readSnapshot(prefs);
  }

  BrickSnapshot _readSnapshot(SharedPreferences prefs) {
    return BrickSnapshot(
      userProfile: _readProfile(prefs),
      habits: _readList(prefs, _habitsKey, Habit.fromJson),
      completions: _readList(prefs, _completionsKey, HabitCompletion.fromJson),
      widgetConfigs: _readList(prefs, _widgetConfigsKey, WidgetConfig.fromJson),
      appSettings: _readSettings(prefs),
      supportPurchases: _readList(
        prefs,
        _supportPurchasesKey,
        SupportPurchase.fromJson,
      ),
      streakRestores: _readList(
        prefs,
        _streakRestoresKey,
        StreakRestore.fromJson,
      ),
    );
  }

  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await _prefs;
    await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
  }

  Future<void> saveHabits(List<Habit> habits) async {
    final prefs = await _prefs;
    await _saveList(prefs, _habitsKey, habits.map((habit) => habit.toJson()));
  }

  Future<void> saveCompletions(List<HabitCompletion> completions) async {
    final prefs = await _prefs;
    await _saveList(
      prefs,
      _completionsKey,
      completions.map((completion) => completion.toJson()),
    );
  }

  Future<void> saveWidgetConfigs(List<WidgetConfig> configs) async {
    final prefs = await _prefs;
    await _saveList(
      prefs,
      _widgetConfigsKey,
      configs.map((config) => config.toJson()),
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await _prefs;
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  Future<void> saveSupportPurchases(List<SupportPurchase> purchases) async {
    final prefs = await _prefs;
    await _saveList(
      prefs,
      _supportPurchasesKey,
      purchases.map((purchase) => purchase.toJson()),
    );
  }

  Future<void> saveStreakRestores(List<StreakRestore> restores) async {
    final prefs = await _prefs;
    await _saveList(
      prefs,
      _streakRestoresKey,
      restores.map((restore) => restore.toJson()),
    );
  }

  UserProfile? _readProfile(SharedPreferences prefs) {
    final raw = prefs.getString(_profileKey);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw) as Map<String, Object?>;
    return UserProfile.fromJson(decoded);
  }

  AppSettings _readSettings(SharedPreferences prefs) {
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return const AppSettings();
    final decoded = jsonDecode(raw) as Map<String, Object?>;
    return AppSettings.fromJson(decoded);
  }

  List<T> _readList<T>(
    SharedPreferences prefs,
    String key,
    T Function(Map<String, Object?> json) fromJson,
  ) {
    final rawItems = prefs.getStringList(key) ?? const [];
    return [
      for (final raw in rawItems)
        fromJson(jsonDecode(raw) as Map<String, Object?>),
    ];
  }

  Future<void> _saveList(
    SharedPreferences prefs,
    String key,
    Iterable<Map<String, Object?>> items,
  ) {
    return prefs.setStringList(key, [
      for (final item in items) jsonEncode(item),
    ]);
  }
}
