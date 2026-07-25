class HistoryEvent {
  const HistoryEvent({
    required this.id,
    required this.action,
    required this.description,
    required this.createdAt,
  });

  final String id;
  final String action;
  final String description;
  final DateTime createdAt;

  factory HistoryEvent.fromMap(Map<String, dynamic> map, {String? id}) {
    return HistoryEvent(
      id: id ?? map['id']?.toString() ?? '',
      action: map['action']?.toString() ?? 'Updated',
      description: map['description']?.toString() ?? '',
      createdAt: _date(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'action': action,
        'description': description,
        'createdAt': createdAt,
      };

  static DateTime _date(dynamic value) {
    if (value is DateTime) return value;
    try {
      final dynamic converted = value?.toDate();
      if (converted is DateTime) return converted;
    } catch (_) {}
    return DateTime.now();
  }
}
