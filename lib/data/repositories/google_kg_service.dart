import 'dart:convert';

import 'package:http/http.dart' as http;

import '../app_config.dart';
import '../../models/finding.dart';
import '../../models/investigation.dart';
import 'osint_source_service.dart';
import 'service_helpers.dart';

class GoogleKgService implements OsintSourceService {
  GoogleKgService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  String get id => 'googlekg';

  @override
  String get displayName => 'Google Knowledge Graph';

  @override
  bool supports(Investigation investigation) =>
      investigation.targetName.trim().isNotEmpty;

  @override
  Future<List<Finding>> search(Investigation investigation) async {
    if (AppConfig.googleApiKey.isEmpty) {
      throw Exception('No GOOGLE_API_KEY set. Run with --dart-define=GOOGLE_API_KEY=your_key');
    }
    final List<Finding> findings = <Finding>[];
    final String name = investigation.targetName.trim();
    if (name.isEmpty) return findings;

    final Uri uri = Uri.https('kgsearch.googleapis.com', '/v1/entities:search', <String, String>{
      'query': name,
      'key': AppConfig.googleApiKey,
      'limit': '5',
      'languages': 'en',
    });

    final http.Response response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Google KG search failed (${response.statusCode}).');
    }

    final Map<String, dynamic> body = jsonDecode(response.body) as Map<String, dynamic>;
    final List<dynamic> items = body['itemListElement'] as List<dynamic>? ?? <dynamic>[];

    for (final dynamic raw in items) {
      final Map<String, dynamic> item = raw as Map<String, dynamic>;
      final Map<String, dynamic>? result = item['result'] as Map<String, dynamic>?;
      if (result == null) continue;

      final String entityName = result['name']?.toString() ?? '';
      final String description = result['description']?.toString() ?? '';
      final double score = (item['resultScore'] as num?)?.toDouble() ?? 0.0;
      final String kgUrl = result['url']?.toString() ?? '';
      final List<dynamic> types = result['@type'] as List<dynamic>? ?? <dynamic>[];
      final String typeStr = types.whereType<String>().join(', ');

      if (entityName.isEmpty) continue;

      final String value = <String>[
        entityName,
        if (description.isNotEmpty) description,
        if (typeStr.isNotEmpty) 'Type: $typeStr',
      ].join(' — ');

      findings.add(ServiceHelpers.finding(
        investigationId: investigation.id,
        category: 'Knowledge Graph',
        label: 'Matched entity',
        value: value,
        sourceName: displayName,
        sourceUrl: kgUrl,
        note: 'Relevance score: ${score.toStringAsFixed(1)}',
      ));

      if (description.isNotEmpty) {
        findings.add(ServiceHelpers.finding(
          investigationId: investigation.id,
          category: 'Reference details',
          label: 'Description',
          value: description,
          sourceName: displayName,
          sourceUrl: kgUrl,
        ));
      }

      final Map<String, dynamic>? detailed = result['detailedDescription'] as Map<String, dynamic>?;
      if (detailed != null) {
        final String articleBody = detailed['articleBody']?.toString() ?? '';
        final String detailUrl = detailed['url']?.toString() ?? '';
        if (articleBody.isNotEmpty) {
          findings.add(ServiceHelpers.finding(
            investigationId: investigation.id,
            category: 'Reference details',
            label: 'Detailed description',
            value: articleBody.length > 500
                ? '${articleBody.substring(0, 500)}…'
                : articleBody,
            sourceName: displayName,
            sourceUrl: detailUrl.isNotEmpty ? detailUrl : kgUrl,
          ));
        }
      }

      final Map<String, dynamic>? image = result['image'] as Map<String, dynamic>?;
      if (image != null) {
        final String imageUrl = image['contentUrl']?.toString() ?? '';
        if (imageUrl.isNotEmpty) {
          findings.add(ServiceHelpers.finding(
            investigationId: investigation.id,
            category: 'Profile',
            label: 'Photo URL',
            value: imageUrl,
            sourceName: displayName,
            sourceUrl: kgUrl,
          ));

          final String imageLicense = image['url']?.toString() ?? '';
          if (imageLicense.isNotEmpty) {
            findings.add(ServiceHelpers.finding(
              investigationId: investigation.id,
              category: 'Reference details',
              label: 'Image source',
              value: imageLicense,
              sourceName: displayName,
              sourceUrl: kgUrl,
            ));
          }
        }
      }

      final Map<String, dynamic>? identifier = result['identifier'] as Map<String, dynamic>?;
      if (identifier != null) {
        final String idVal = identifier['value']?.toString() ?? '';
        if (idVal.isNotEmpty) {
          findings.add(ServiceHelpers.finding(
            investigationId: investigation.id,
            category: 'Reference details',
            label: 'Knowledge Graph ID',
            value: idVal,
            sourceName: displayName,
            sourceUrl: kgUrl,
          ));
        }
      }

      final Map<String, dynamic>? sameAs = result['sameAs'] as Map<String, dynamic>?;
      if (sameAs != null) {
        for (final MapEntry<String, dynamic> entry in sameAs.entries) {
          final String link = entry.value?.toString() ?? '';
          if (link.isNotEmpty && (link.contains('wikipedia') || link.contains('facebook') ||
              link.contains('twitter') || link.contains('instagram') ||
              link.contains('imdb'))) {
            findings.add(ServiceHelpers.finding(
              investigationId: investigation.id,
              category: 'Social Media Profiles',
              label: entry.key,
              value: link,
              sourceName: displayName,
              sourceUrl: link,
            ));
          }
        }
      }
    }

    return findings;
  }
}
