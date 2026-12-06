import 'package:cloud_firestore/cloud_firestore.dart';

class FounderSupporter {
  const FounderSupporter({
    required this.id,
    required this.displayName,
    required this.coffeeCount,
    required this.supportCount,
    required this.firstSupportedAt,
    required this.lastSupportedAt,
    required this.isActive,
  });

  final String id;
  final String displayName;
  final int coffeeCount;
  final int supportCount;
  final DateTime? firstSupportedAt;
  final DateTime? lastSupportedAt;
  final bool isActive;

  factory FounderSupporter.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? const <String, dynamic>{};
    final rawName = data['displayName'];

    return FounderSupporter(
      id: document.id,
      displayName: rawName is String && rawName.trim().isNotEmpty
          ? rawName.trim()
          : 'Anonymous',
      coffeeCount: _readCount(data['coffeeCount']),
      supportCount: _readCount(data['supportCount']),
      firstSupportedAt: _readDate(data['firstSupportedAt']),
      lastSupportedAt: _readDate(data['lastSupportedAt']),
      isActive: data['active'] != false,
    );
  }

  static int _readCount(Object? value) {
    if (value is num) return value.isNegative ? 0 : value.toInt();
    return 0;
  }

  static DateTime? _readDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
