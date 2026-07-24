import '../../models/enums.dart';
import '../../models/finding.dart';
import 'id_utils.dart';

class ServiceHelpers {
  ServiceHelpers._();

  static Finding finding({
    required String investigationId,
    required String category,
    required String label,
    required String value,
    required String sourceName,
    String sourceUrl = '',
    String note = '',
  }) {
    return Finding(
      id: IdUtils.create(sourceName.toLowerCase().replaceAll(' ', '_')),
      investigationId: investigationId,
      category: category,
      label: label,
      value: value,
      sourceName: sourceName,
      sourceUrl: sourceUrl,
      confidence: ConfidenceLevel.unconfirmed,
      reviewStatus: FindingReviewStatus.pending,
      note: note,
      collectedAt: DateTime.now(),
    );
  }

  static String stripHtml(String input) {
    return input
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&quot;', '"')
        .replaceAll('&#039;', "'")
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .trim();
  }
}
