class BatchModel {
  const BatchModel({
    required this.batch,
    required this.semesterId,
  });

  final String batch; // e.g. "2023" (also Firestore document ID)
  final String semesterId; // current semester ID of this batch

  factory BatchModel.fromMap(String id, Map<String, dynamic> map) {
    return BatchModel(
      batch: (map['batch'] as String? ?? id).trim(),
      semesterId: (map['semesterId'] as String? ?? '').trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'batch': batch.trim(),
      'semesterId': semesterId.trim(),
    };
  }
}
