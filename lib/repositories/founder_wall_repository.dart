import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/founder_supporter.dart';

abstract class FounderWallRepository {
  Stream<List<FounderSupporter>> watchSupporters();
}

class FirestoreFounderWallRepository implements FounderWallRepository {
  FirestoreFounderWallRepository({FirebaseFirestore? firestore})
    : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  @override
  Stream<List<FounderSupporter>> watchSupporters() {
    return _db
        .collection('foundersWall')
        .orderBy('firstSupportedAt')
        .limit(200)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map(FounderSupporter.fromFirestore)
              .where((supporter) => supporter.isActive)
              .toList(growable: false);
        });
  }
}
