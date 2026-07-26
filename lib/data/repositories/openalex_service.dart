import 'dart:convert';

import 'package:http/http.dart' as http;

import '../app_config.dart';
import '../../models/enums.dart';
import '../../models/finding.dart';
import '../../models/investigation.dart';
import 'osint_source_service.dart';
import 'service_helpers.dart';

class OpenAlexService implements OsintSourceService {
  OpenAlexService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  String get id => 'openalex';

  @override
  String get displayName => 'OpenAlex';

  @override
  bool supports(Investigation investigation) =>
      investigation.targetType == InvestigationType.person;

  @override
  Future<List<Finding>> search(Investigation investigation) async {
    final Map<String, String> query = <String, String>{
      'search': investigation.targetName,
      'per-page': '5',
    };
    if (AppConfig.openAlexApiKey.isNotEmpty) {
      query['api_key'] = AppConfig.openAlexApiKey;
    }
    final Uri uri = Uri.https('api.openalex.org', '/authors', query);
    final http.Response response = await _client.get(uri, headers: <String, String>{
      'User-Agent': 'TrustMeBro-School-Project/1.0',
    });
    if (response.statusCode != 200) {
      throw Exception('OpenAlex search failed (${response.statusCode}).');
    }
    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;
    final List<dynamic> results = body['results'] as List<dynamic>? ?? <dynamic>[];
    final List<Finding> findings = <Finding>[];
    for (final dynamic raw in results) {
      final Map<String, dynamic> author = raw as Map<String, dynamic>;
      final String name = author['display_name']?.toString() ?? 'Unknown author';
      final String idValue = author['id']?.toString() ?? '';
      final String orcid = author['orcid']?.toString() ?? '';
      final String works = author['works_count']?.toString() ?? '0';
      final String citations = author['cited_by_count']?.toString() ?? '0';
      String institution = '';
      final List<dynamic> institutions =
          author['last_known_institutions'] as List<dynamic>? ?? <dynamic>[];
      if (institutions.isNotEmpty && institutions.first is Map<String, dynamic>) {
        institution = (institutions.first as Map<String, dynamic>)['display_name']
                ?.toString() ??
            '';
      }
      final String details = <String>[
        name,
        if (institution.isNotEmpty) institution,
        '$works works',
        '$citations citations',
        if (orcid.isNotEmpty) 'ORCID: $orcid',
      ].join(' • ');
      findings.add(ServiceHelpers.finding(
        investigationId: investigation.id,
        category: 'Academic profile',
        label: 'Possible OpenAlex author',
        value: details,
        sourceName: displayName,
        sourceUrl: idValue,
      ));
    }
    return findings;
  }
}
