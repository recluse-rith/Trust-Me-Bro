import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/finding.dart';
import '../../models/investigation.dart';
import 'osint_source_service.dart';
import 'service_helpers.dart';

class CrossrefService implements OsintSourceService {
  CrossrefService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  String get id => 'crossref';

  @override
  String get displayName => 'Crossref Publications';

  @override
  bool supports(Investigation investigation) => true;

  @override
  Future<List<Finding>> search(Investigation investigation) async {
    final String query = investigation.targetName.trim();
    if (query.isEmpty) return <Finding>[];

    final Uri uri = Uri.https('api.crossref.org', '/works', <String, String>{
      'query': query,
      'rows': '8',
    });

    final http.Response response = await _client.get(uri, headers: <String, String>{
      'User-Agent': 'TrustMeBro-School-Project/1.0',
    });

    if (response.statusCode != 200) {
      throw Exception('Crossref search failed (${response.statusCode}).');
    }

    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;
    final Map<String, dynamic>? message =
        body['message'] as Map<String, dynamic>?;
    if (message == null) return <Finding>[];

    final List<dynamic> items = message['items'] as List<dynamic>? ?? <dynamic>[];
    final List<Finding> findings = <Finding>[];

    for (final dynamic raw in items.take(8)) {
      final Map<String, dynamic> item = raw as Map<String, dynamic>;
      final List<String> titles = (item['title'] as List<dynamic>?)
              ?.map((dynamic t) => t.toString())
              .toList() ??
          <String>[];
      final String title = titles.isNotEmpty ? titles.first : 'Untitled';

      final List<dynamic> authors =
          item['author'] as List<dynamic>? ?? <dynamic>[];
      final List<String> authorNames = authors
          .map((dynamic a) {
            final Map<String, dynamic> author = a as Map<String, dynamic>;
            final String given = author['given']?.toString() ?? '';
            final String family = author['family']?.toString() ?? '';
            return '$given $family'.trim();
          })
          .where((String n) => n.isNotEmpty)
          .toList();

      final String publisher = item['publisher']?.toString() ?? '';
      final String date = _extractDate(item);
      final String doi = item['DOI']?.toString() ?? '';
      final String type = (item['type']?.toString() ?? 'publication').replaceAll('_', ' ');

      final String authorsStr =
          authorNames.isEmpty ? '' : ' by ${authorNames.take(3).join(', ')}';
      final String pubStr =
          publisher.isNotEmpty ? ' ($publisher)' : '';
      final String doiUrl =
          doi.isNotEmpty ? 'https://doi.org/$doi' : '';

      findings.add(ServiceHelpers.finding(
        investigationId: investigation.id,
        category: 'Publications',
        label: date.isNotEmpty ? '$type ($date)' : type,
        value: '$title$authorsStr$pubStr',
        sourceName: displayName,
        sourceUrl: doiUrl,
      ));
    }

    final int total = message['total-results'] is int
        ? message['total-results'] as int
        : 0;
    if (findings.isEmpty && total > 0) {
      findings.add(ServiceHelpers.finding(
        investigationId: investigation.id,
        category: 'Publications',
        label: 'Search notice',
        value: '$total publication(s) found but no details available.',
        sourceName: displayName,
        sourceUrl: 'https://search.crossref.org',
      ));
    }

    return findings;
  }

  String _extractDate(Map<String, dynamic> item) {
    final Map<String, dynamic>? issued =
        item['issued'] as Map<String, dynamic>?;
    if (issued == null) return '';
    final List<dynamic>? parts =
        issued['date-parts'] as List<dynamic>?;
    if (parts == null || parts.isEmpty) return '';
    final List<dynamic> first = parts.first as List<dynamic>;
    if (first.isEmpty) return '';
    return first.first.toString();
  }
}
