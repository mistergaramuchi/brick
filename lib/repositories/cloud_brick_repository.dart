import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_settings.dart';
import '../models/habit.dart';
import '../models/habit_completion.dart';
import '../models/streak_restore.dart';
import '../models/support_purchase.dart';
import '../models/user_profile.dart';
import '../models/widget_config.dart';
import 'local_brick_repository.dart';

abstract class BrickCloudRepository {
  Future<BrickSnapshot?> load(String userId);
  Future<void> save(BrickSnapshot snapshot);
}

class FirestoreBrickCloudRepository implements BrickCloudRepository {
  FirestoreBrickCloudRepository({FirebaseFirestore? firestore})
    : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  @override
  Future<BrickSnapshot?> load(String userId) async {
    final userRef = _db.collection('users').doc(userId);
    const options = GetOptions(source: Source.server);
    final userDoc = await userRef.get(options);
    final dataDoc = await userRef
        .collection('data')
        .doc('snapshot')
        .get(options);

    if (!userDoc.exists && !dataDoc.exists) return null;

    final userData = userDoc.data();
    final snapshotData = dataDoc.data() ?? const <String, Object?>{};
    final profileRaw = userData?['profile'];
    final settingsRaw = snapshotData['appSettings'];

    return BrickSnapshot(
      userProfile: profileRaw is Map
          ? UserProfile.fromJson(_objectMap(profileRaw))
          : null,
      habits: _readList(snapshotData['habits'], Habit.fromJson),
      completions: _readList(
        snapshotData['completions'],
        HabitCompletion.fromJson,
      ),
      widgetConfigs: _readList(
        snapshotData['widgetConfigs'],
        WidgetConfig.fromJson,
      ),
      appSettings: settingsRaw is Map
          ? AppSettings.fromJson(_objectMap(settingsRaw))
          : const AppSettings(),
      supportPurchases: _readList(
        snapshotData['supportPurchases'],
        SupportPurchase.fromJson,
      ),
      streakRestores: _readList(
        snapshotData['streakRestores'],
        StreakRestore.fromJson,
      ),
    );
  }

  @override
  Future<void> save(BrickSnapshot snapshot) async {
    final profile = snapshot.userProfile;
    if (profile == null || profile.authProvider == AuthProvider.local) {
      return;
    }

    final userRef = _db.collection('users').doc(profile.id);
    final batch = _db.batch();
    batch.set(userRef, {
      'profile': profile.toJson(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(userRef.collection('data').doc('snapshot'), {
      'appSettings': snapshot.appSettings.toJson(),
      'habits': [for (final habit in snapshot.habits) habit.toJson()],
      'completions': [
        for (final completion in snapshot.completions) completion.toJson(),
      ],
      'widgetConfigs': [
        for (final config in snapshot.widgetConfigs) config.toJson(),
      ],
      'supportPurchases': [
        for (final purchase in snapshot.supportPurchases) purchase.toJson(),
      ],
      'streakRestores': [
        for (final restore in snapshot.streakRestores) restore.toJson(),
      ],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  List<T> _readList<T>(
    Object? raw,
    T Function(Map<String, Object?> json) fromJson,
  ) {
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) fromJson(_objectMap(item)),
    ];
  }

  static Map<String, Object?> _objectMap(Map raw) {
    return {for (final entry in raw.entries) entry.key.toString(): entry.value};
  }
}
