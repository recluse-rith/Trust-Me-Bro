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
      label: stripHtml(label),
      value: stripHtml(value),
      sourceName: sourceName,
      sourceUrl: sourceUrl,
      confidence: ConfidenceLevel.unconfirmed,
      reviewStatus: FindingReviewStatus.pending,
      note: stripHtml(note),
      collectedAt: DateTime.now(),
    );
  }

  static String stripHtml(String input) {
    String result = input
        .replaceAll(RegExp(r'<style[^>]*>.*?</style>', dotAll: true, caseSensitive: false), '')
        .replaceAll(RegExp(r'<script[^>]*>.*?</script>', dotAll: true, caseSensitive: false), '')
        .replaceAll(RegExp(r'<[^>]*>'), '');
    result = result
        .replaceAll('&quot;', '"')
        .replaceAll('&#039;', "'")
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&#160;', ' ')
        .replaceAll('&#91;', '[')
        .replaceAll('&#93;', ']')
        .replaceAll('&#8211;', '-')
        .replaceAll('&#8212;', '-')
        .replaceAll('&#8216;', "'")
        .replaceAll('&#8217;', "'")
        .replaceAll('&#8220;', '"')
        .replaceAll('&#8221;', '"')
        .replaceAll('&#8230;', '...')
        .replaceAll('&#x27;', "'")
        .replaceAll('&#x2F;', '/');
    result = result.replaceAllMapped(
      RegExp(r'&#(\d+);'),
      (Match m) => String.fromCharCode(int.parse(m.group(1)!)),
    );
    result = result.replaceAll(RegExp(r'\[\d+\]'), '');
    return result.trim();
  }
}
