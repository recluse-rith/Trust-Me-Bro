import 'enums.dart';

class Finding {
  const Finding({
    required this.id,
    required this.investigationId,
    required this.category,
    required this.label,
    required this.value,
    required this.sourceName,
    required this.sourceUrl,
    required this.confidence,
    required this.reviewStatus,
    required this.note,
    required this.collectedAt,
  });

  final String id;
  final String investigationId;
  final String category;
  final String label;
  final String value;
  final String sourceName;
  final String sourceUrl;
  final ConfidenceLevel confidence;
  final FindingReviewStatus reviewStatus;
  final String note;
  final DateTime collectedAt;

  Finding copyWith({
    String? id,
    String? investigationId,
    String? category,
    String? label,
    String? value,
    String? sourceName,
    String? sourceUrl,
    ConfidenceLevel? confidence,
    FindingReviewStatus? reviewStatus,
    String? note,
    DateTime? collectedAt,
  }) {
    return Finding(
      id: id ?? this.id,
      investigationId: investigationId ?? this.investigationId,
      category: category ?? this.category,
      label: label ?? this.label,
      value: value ?? this.value,
      sourceName: sourceName ?? this.sourceName,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      confidence: confidence ?? this.confidence,
      reviewStatus: reviewStatus ?? this.reviewStatus,
      note: note ?? this.note,
      collectedAt: collectedAt ?? this.collectedAt,
    );
  }

  factory Finding.fromMap(Map<String, dynamic> map, {String? id}) {
    return Finding(
      id: id ?? map['id']?.toString() ?? '',
      investigationId: map['investigationId']?.toString() ?? '',
      category: map['category']?.toString() ?? 'General',
      label: map['label']?.toString() ?? 'Finding',
      value: map['value']?.toString() ?? '',
      sourceName: map['sourceName']?.toString() ?? 'Unknown',
      sourceUrl: map['sourceUrl']?.toString() ?? '',
      confidence: _confidence(map['confidence']),
      reviewStatus: _review(map['reviewStatus']),
      note: map['note']?.toString() ?? '',
      collectedAt: _date(map['collectedAt']),
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'investigationId': investigationId,
        'category': category,
        'label': label,
        'value': value,
        'sourceName': sourceName,
        'sourceUrl': sourceUrl,
        'confidence': confidence.name,
        'reviewStatus': reviewStatus.name,
        'note': note,
        'collectedAt': collectedAt,
      };

  static ConfidenceLevel _confidence(dynamic value) =>
      ConfidenceLevel.values.firstWhere(
        (ConfidenceLevel item) => item.name == value?.toString(),
        orElse: () => ConfidenceLevel.unconfirmed,
      );

  static FindingReviewStatus _review(dynamic value) =>
      FindingReviewStatus.values.firstWhere(
        (FindingReviewStatus item) => item.name == value?.toString(),
        orElse: () => FindingReviewStatus.pending,
      );

  static DateTime _date(dynamic value) {
    if (value is DateTime) return value;
    try {
      final dynamic converted = value?.toDate();
      if (converted is DateTime) return converted;
    } catch (_) {}
    return DateTime.now();
  }
}
