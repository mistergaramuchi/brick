enum SupportPurchaseStatus { simulated }

class SupportPurchase {
  const SupportPurchase({
    required this.id,
    required this.productId,
    required this.status,
    required this.grantsRestore,
    required this.createdAt,
  });

  final String id;
  final String productId;
  final SupportPurchaseStatus status;
  final bool grantsRestore;
  final DateTime createdAt;

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'productId': productId,
      'status': status.name,
      'grantsRestore': grantsRestore,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory SupportPurchase.fromJson(Map<String, Object?> json) {
    return SupportPurchase(
      id: json['id'] as String,
      productId: json['productId'] as String,
      status: SupportPurchaseStatus.values.firstWhere(
        (value) => value.name == json['status'],
        orElse: () => SupportPurchaseStatus.simulated,
      ),
      grantsRestore: json['grantsRestore'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
