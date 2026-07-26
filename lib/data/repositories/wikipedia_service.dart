import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/finding.dart';
import '../../models/investigation.dart';
import 'osint_source_service.dart';
import 'service_helpers.dart';

class WikipediaService implements OsintSourceService {
  WikipediaService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  String get id => 'wikipedia';

  @override
  String get displayName => 'Wikipedia';

  @override
  bool supports(Investigation investigation) => true;

  @override
  Future<List<Finding>> search(Investigation investigation) async {
    final Uri uri = Uri.https(
      'en.wikipedia.org',
      '/w/rest.php/v1/search/page',
      <String, String>{'q': investigation.targetName, 'limit': '5'},
    );
    final http.Response response = await _client.get(uri, headers: <String, String>{
      'User-Agent': 'TrustMeBro-School-Project/1.0',
    });
    if (response.statusCode != 200) {
      throw Exception('Wikipedia search failed (${response.statusCode}).');
    }
    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;
    final List<dynamic> pages = body['pages'] as List<dynamic>? ?? <dynamic>[];
    final List<Finding> findings = <Finding>[];
    for (final dynamic raw in pages) {
      final Map<String, dynamic> page = raw as Map<String, dynamic>;
      final String title = page['title']?.toString() ?? 'Wikipedia result';
      final String key = page['key']?.toString() ?? title.replaceAll(' ', '_');
      final String description = page['description']?.toString() ?? '';
      final String excerpt =
          ServiceHelpers.stripHtml(page['excerpt']?.toString() ?? '');
      final String value = <String>[title, description, excerpt]
          .where((String part) => part.trim().isNotEmpty)
          .join(' — ');
      findings.add(ServiceHelpers.finding(
        investigationId: investigation.id,
        category: 'Public reference',
        label: 'Possible Wikipedia article',
        value: value,
        sourceName: displayName,
        sourceUrl: 'https://en.wikipedia.org/wiki/${Uri.encodeComponent(key)}',
        note: 'Public reference material — not proof of identity.',
      ));
    }
    return findings;
  }
}
