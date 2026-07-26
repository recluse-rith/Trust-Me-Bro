import 'package:flutter_test/flutter_test.dart';
import 'package:trust_me_bro/models/enums.dart';
import 'package:trust_me_bro/models/finding.dart';
import 'package:trust_me_bro/models/investigation.dart';

void main() {
  test('investigation map round trip preserves core data', () {
    final DateTime now = DateTime(2026, 7, 20);
    final Investigation original = Investigation(
      id: 'i1',
      ownerId: 'u1',
      title: 'Test',
      targetType: InvestigationType.person,
      targetName: 'A Person',
      username: 'aperson',
      email: '',
      company: '',
      country: 'Cambodia',
      city: 'Phnom Penh',
      domain: '',
      website: '',
      occupation: '',
      industry: '',
      description: '',
      status: InvestigationStatus.active,
      selectedSources: const <String>['github'],
      createdAt: now,
      updatedAt: now,
    );
    final Investigation restored = Investigation.fromMap(original.toMap());
    expect(restored.title, original.title);
    expect(restored.targetType, InvestigationType.person);
    expect(restored.selectedSources, contains('github'));
  });

  test('finding map round trip preserves review state', () {
    final Finding original = Finding(
      id: 'f1',
      investigationId: 'i1',
      category: 'General',
      label: 'Name',
      value: 'Example',
      sourceName: 'Manual',
      sourceUrl: '',
      confidence: ConfidenceLevel.confirmed,
      reviewStatus: FindingReviewStatus.accepted,
      note: '',
      collectedAt: DateTime(2026, 7, 20),
    );
    final Finding restored = Finding.fromMap(original.toMap());
    expect(restored.confidence, ConfidenceLevel.confirmed);
    expect(restored.reviewStatus, FindingReviewStatus.accepted);
  });
}
