import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/finding.dart';
import '../../models/investigation.dart';
import 'osint_source_service.dart';
import 'service_helpers.dart';

class DuckDuckGoService implements OsintSourceService {
  DuckDuckGoService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  String get id => 'duckduckgo';

  @override
  String get displayName => 'DuckDuckGo Reference';

  @override
  bool supports(Investigation investigation) => true;

  @override
  Future<List<Finding>> search(Investigation investigation) async {
    final String query = investigation.targetName.trim();
    if (query.isEmpty) return <Finding>[];

    final Uri uri = Uri.https('api.duckduckgo.com', '/', <String, String>{
      'q': query,
      'format': 'json',
      'no_html': '1',
      'skip_disambig': '1',
    });

    final http.Response response = await _client.get(uri, headers: <String, String>{
      'User-Agent': 'TrustMeBro-School-Project/1.0',
    });

    if (response.statusCode != 200) {
      throw Exception('DuckDuckGo lookup failed (${response.statusCode}).');
    }

    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;
    final List<Finding> findings = <Finding>[];
    final String abstractText = body['AbstractText']?.toString() ?? '';
    final String heading = body['Heading']?.toString() ?? '';
    final String source = body['AbstractSource']?.toString() ?? '';
    final String abstractUrl = body['AbstractURL']?.toString() ?? '';

    if (heading.isEmpty && abstractText.isEmpty) return <Finding>[];

    String imageUrl = body['Image']?.toString() ?? '';
    if (imageUrl.startsWith('/')) {
      imageUrl = 'https://duckduckgo.com$imageUrl';
    }

    if (abstractText.isNotEmpty) {
      findings.add(ServiceHelpers.finding(
        investigationId: investigation.id,
        category: 'Reference summary',
        label: heading.isNotEmpty ? heading : 'Summary',
        value: abstractText,
        sourceName: displayName,
        sourceUrl: abstractUrl,
        note: source.isNotEmpty ? 'Source: $source' : 'Summary from DuckDuckGo.',
      ));

      if (imageUrl.isNotEmpty) {
        findings.add(ServiceHelpers.finding(
          investigationId: investigation.id,
          category: 'Profile',
          label: 'Photo URL',
          value: imageUrl,
          sourceName: displayName,
          sourceUrl: abstractUrl,
        ));
      }

    }

    final Map<String, dynamic>? infobox =
        body['Infobox'] as Map<String, dynamic>?;
    if (infobox != null) {
      final List<dynamic> content =
          infobox['content'] as List<dynamic>? ?? <dynamic>[];
      for (final dynamic raw in content) {
        final Map<String, dynamic> entry = raw as Map<String, dynamic>;
        final String dataType = entry['data_type']?.toString() ?? '';
        if (dataType == 'wikidata_id' || dataType == 'wd_description' ||
            dataType == 'wikidata_label' || dataType == 'wikidata_aliases' ||
            dataType == 'instance') {
          continue;
        }
        final String label = entry['label']?.toString() ?? '';
        final String value = _resolveValue(entry['value']);
        if (label.isEmpty || value.isEmpty) continue;
        findings.add(ServiceHelpers.finding(
          investigationId: investigation.id,
          category: 'Reference details',
          label: label,
          value: value,
          sourceName: displayName,
          sourceUrl: abstractUrl,
        ));
      }
    }

    return findings;
  }

  String _resolveValue(dynamic value) {
    if (value == null) return '';
    if (value is String) return value.trim();
    if (value is Map) {
      if (value.containsKey('value')) {
        final dynamic inner = value['value'];
        if (inner is Map && inner.containsKey('time')) {
          return _formatTime(inner['time']?.toString() ?? '',
              (inner['precision'] as int?) ?? 0);
        }
        if (inner is Map && inner.containsKey('text')) {
          return inner['text']?.toString() ?? '';
        }
        return inner?.toString() ?? '';
      }
      if (value.containsKey('label')) return value['label']?.toString() ?? '';
      if (value.containsKey('time')) {
        return _formatTime(value['time']?.toString() ?? '',
            (value['precision'] as int?) ?? 0);
      }
      if (value.containsKey('text')) {
        return value['text']?.toString() ?? '';
      }
    }
    if (value is List) {
      return value.map((dynamic e) => _resolveValue(e)).join(', ');
    }
    if (value is num) return value.toString();
    return value.toString().trim();
  }

  String _formatTime(String time, int precision) {
    if (time.isEmpty) return '';
    String cleaned = time.replaceFirst(RegExp(r'^\+'), '');
    cleaned = cleaned.split('T').first;
    if (precision <= 9) {
      try {
        return DateTime.parse(cleaned).year.toString();
      } catch (_) {
        return cleaned.split('-').first;
      }
    }
    return cleaned;
  }
}
