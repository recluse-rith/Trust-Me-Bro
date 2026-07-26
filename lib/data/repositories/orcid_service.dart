import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/finding.dart';
import '../../models/investigation.dart';
import 'osint_source_service.dart';
import 'service_helpers.dart';

class OrcidService implements OsintSourceService {
  OrcidService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  String get id => 'orcid';

  @override
  String get displayName => 'ORCID Researcher';

  @override
  bool supports(Investigation investigation) => true;

  @override
  Future<List<Finding>> search(Investigation investigation) async {
    final String name = investigation.targetName.trim();
    if (name.isEmpty) return <Finding>[];

    final List<Finding> findings = <Finding>[];

    final List<String> ids = await _searchOrcids(name);
    for (final String orcid in ids.take(5)) {
      final String recordUrl = 'https://orcid.org/$orcid';
      findings.add(ServiceHelpers.finding(
        investigationId: investigation.id,
        category: 'Academic identity',
        label: 'Possible ORCID profile',
        value: orcid,
        sourceName: displayName,
        sourceUrl: recordUrl,
      ));

      final Map<String, dynamic>? details = await _fetchRecord(orcid);
      if (details == null) continue;

      final Map<String, dynamic>? person =
          details['person'] as Map<String, dynamic>?;
      if (person == null) continue;

      final Map<String, dynamic>? nameInfo =
          person['name'] as Map<String, dynamic>?;
      if (nameInfo != null) {
        final String given = nameInfo['given-names']?['value']?.toString() ?? '';
        final String family = nameInfo['family-name']?['value']?.toString() ?? '';
        final String credit = nameInfo['credit-name']?['value']?.toString() ?? '';
        if (credit.isNotEmpty && credit != '$given $family') {
          findings.add(ServiceHelpers.finding(
            investigationId: investigation.id,
            category: 'Academic identity',
            label: 'Known as',
            value: credit,
            sourceName: displayName,
            sourceUrl: recordUrl,
          ));
        }
      }

      final Map<String, dynamic>? keywordsMap =
          person['keywords'] as Map<String, dynamic>?;
      final List<dynamic> keywords =
          keywordsMap?['keyword'] as List<dynamic>? ?? <dynamic>[];
      for (final dynamic raw in keywords) {
        final String kw = (raw as Map<String, dynamic>)['content']?.toString() ?? '';
        if (kw.isNotEmpty) {
          findings.add(ServiceHelpers.finding(
            investigationId: investigation.id,
            category: 'Academic identity',
            label: 'Research keyword',
            value: kw,
            sourceName: displayName,
            sourceUrl: recordUrl,
          ));
        }
      }

      final Map<String, dynamic>? bio =
          person['biography'] as Map<String, dynamic>?;
      if (bio != null) {
        final String bioText = bio['content']?.toString() ?? '';
        if (bioText.isNotEmpty) {
          findings.add(ServiceHelpers.finding(
            investigationId: investigation.id,
            category: 'Academic identity',
            label: 'Biography',
            value: bioText.length > 200
                ? '${bioText.substring(0, 200)}…'
                : bioText,
            sourceName: displayName,
            sourceUrl: recordUrl,
          ));
        }
      }

      final Map<String, dynamic>? externalIds =
          person['external-identifiers'] as Map<String, dynamic>?;
      if (externalIds != null) {
        final List<dynamic> idsList =
            externalIds['external-identifier'] as List<dynamic>? ?? <dynamic>[];
        for (final dynamic raw in idsList) {
          final Map<String, dynamic> entry = raw as Map<String, dynamic>;
          final String extType =
              entry['external-id-type']?.toString() ?? '';
          final String extValue =
              entry['external-id-value']?.toString() ?? '';
          if (extType.isNotEmpty && extValue.isNotEmpty) {
            findings.add(ServiceHelpers.finding(
              investigationId: investigation.id,
              category: 'Academic identity',
              label: '$extType ID',
              value: extValue,
              sourceName: displayName,
              sourceUrl: recordUrl,
            ));
          }
        }
      }
    }

    return findings;
  }

  Future<List<String>> _searchOrcids(String query) async {
    final Uri uri = Uri.https('pub.orcid.org', '/v3.0/search', <String, String>{
      'q': query,
      'rows': '5',
    });
    try {
      final http.Response response = await _client.get(uri, headers: <String, String>{
        'Accept': 'application/json',
        'User-Agent': 'TrustMeBro-School-Project/1.0',
      });
      if (response.statusCode != 200) return <String>[];
      final Map<String, dynamic> body =
          jsonDecode(response.body) as Map<String, dynamic>;
      final List<dynamic> result =
          body['result'] as List<dynamic>? ?? <dynamic>[];
      return result
          .map((dynamic r) =>
              (r['orcid-identifier'] as Map<String, dynamic>?)?['path']
                  ?.toString() ??
              '')
          .where((String p) => p.isNotEmpty)
          .toList();
    } catch (_) {
      return <String>[];
    }
  }

  Future<Map<String, dynamic>?> _fetchRecord(String orcid) async {
    final Uri uri = Uri.https('pub.orcid.org', '/v3.0/$orcid/record');
    try {
      final http.Response response = await _client.get(uri, headers: <String, String>{
        'Accept': 'application/json',
        'User-Agent': 'TrustMeBro-School-Project/1.0',
      });
      if (response.statusCode != 200) return null;
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }
}
