import 'enums.dart';

class Investigation {
  const Investigation({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.targetType,
    required this.targetName,
    required this.username,
    required this.email,
    required this.company,
    required this.country,
    required this.city,
    required this.domain,
    required this.website,
    required this.occupation,
    required this.industry,
    required this.description,
    required this.status,
    required this.selectedSources,
    required this.createdAt,
    required this.updatedAt,
    this.customProfile,
  });

  final String id;
  final String ownerId;
  final String title;
  final InvestigationType targetType;
  final String targetName;
  final String username;
  final String email;
  final String company;
  final String country;
  final String city;
  final String domain;
  final String website;
  final String occupation;
  final String industry;
  final String description;
  final InvestigationStatus status;
  final List<String> selectedSources;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Map<String, String>? customProfile;

  Investigation copyWith({
    String? id,
    String? ownerId,
    String? title,
    InvestigationType? targetType,
    String? targetName,
    String? username,
    String? email,
    String? company,
    String? country,
    String? city,
    String? domain,
    String? website,
    String? occupation,
    String? industry,
    String? description,
    InvestigationStatus? status,
    List<String>? selectedSources,
    DateTime? createdAt,
    DateTime? updatedAt,
    Map<String, String>? customProfile,
  }) {
    return Investigation(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      targetType: targetType ?? this.targetType,
      targetName: targetName ?? this.targetName,
      username: username ?? this.username,
      email: email ?? this.email,
      company: company ?? this.company,
      country: country ?? this.country,
      city: city ?? this.city,
      domain: domain ?? this.domain,
      website: website ?? this.website,
      occupation: occupation ?? this.occupation,
      industry: industry ?? this.industry,
      description: description ?? this.description,
      status: status ?? this.status,
      selectedSources: selectedSources ?? this.selectedSources,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      customProfile: customProfile ?? this.customProfile,
    );
  }

  factory Investigation.fromMap(Map<String, dynamic> map, {String? id}) {
    return Investigation(
      id: id ?? map['id']?.toString() ?? '',
      ownerId: map['ownerId']?.toString() ?? '',
      title: map['title']?.toString() ?? 'Untitled investigation',
      targetType: _type(map['targetType']),
      targetName: map['targetName']?.toString() ?? '',
      username: map['username']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      company: map['company']?.toString() ?? '',
      country: map['country']?.toString() ?? '',
      city: map['city']?.toString() ?? '',
      domain: map['domain']?.toString() ?? '',
      website: map['website']?.toString() ?? '',
      occupation: map['occupation']?.toString() ?? '',
      industry: map['industry']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      status: _status(map['status']),
      selectedSources: (map['selectedSources'] as List<dynamic>? ?? <dynamic>[])
          .map((dynamic value) => value.toString())
          .toList(),
      createdAt: _date(map['createdAt']),
      updatedAt: _date(map['updatedAt']),
      customProfile: (map['customProfile'] as Map<String, dynamic>?)
          ?.map((String k, dynamic v) => MapEntry<String, String>(k, v.toString())),
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'ownerId': ownerId,
        'title': title,
        'targetType': targetType.name,
        'targetName': targetName,
        'username': username,
        'email': email,
        'company': company,
        'country': country,
        'city': city,
        'domain': domain,
        'website': website,
        'occupation': occupation,
        'industry': industry,
        'description': description,
        'status': status.name,
        'selectedSources': selectedSources,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
        'customProfile': customProfile,
      };

  static InvestigationType _type(dynamic value) =>
      InvestigationType.values.firstWhere(
        (InvestigationType item) => item.name == value?.toString(),
        orElse: () => InvestigationType.person,
      );

  static InvestigationStatus _status(dynamic value) =>
      InvestigationStatus.values.firstWhere(
        (InvestigationStatus item) => item.name == value?.toString(),
        orElse: () => InvestigationStatus.active,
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
