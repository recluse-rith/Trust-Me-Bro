import 'dart:convert';

import 'package:http/http.dart' as http;

import '../app_config.dart';
import '../../models/finding.dart';
import '../../models/investigation.dart';
import 'osint_source_service.dart';
import 'service_helpers.dart';

class EmailRepService implements OsintSourceService {
  EmailRepService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  String get id => 'emailrep';

  @override
  String get displayName => 'EmailRep.io';

  @override
  bool supports(Investigation investigation) =>
      investigation.email.trim().isNotEmpty;

  @override
  Future<List<Finding>> search(Investigation investigation) async {
    final String email = investigation.email.trim();
    if (email.isEmpty) return <Finding>[];

    final Map<String, String> headers = <String, String>{
      'User-Agent': 'TrustMeBro-School-Project/1.0',
      'Accept': 'application/json',
    };
    if (AppConfig.emailRepApiKey.isNotEmpty) {
      headers['Key'] = AppConfig.emailRepApiKey;
    }

    final Uri uri = Uri.https('emailrep.io', '/$email');
    final http.Response response = await _client.get(uri, headers: headers);

    if (response.statusCode == 401 || response.statusCode == 403) {
      if (AppConfig.emailRepApiKey.isEmpty) {
        throw Exception(
          'EmailRep unauthenticated API is currently disabled. '
          'Get a free key at emailrep.io and run with '
          '--dart-define=EMAILREP_API_KEY=your_key',
        );
      }
      throw Exception('EmailRep API key rejected (${response.statusCode}).');
    }
    if (response.statusCode == 404) {
      return <Finding>[];
    }
    if (response.statusCode != 200) {
      throw Exception('EmailRep lookup failed (${response.statusCode}).');
    }

    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;
    final List<Finding> findings = <Finding>[];
    final String sourceUrl = 'https://emailrep.io/$email';

    final String reputation = body['reputation']?.toString() ?? 'unknown';
    final bool suspicious = body['suspicious'] == true;
    final int references = body['references'] is int ? body['references'] as int : 0;

    final List<String> tags = (body['tags'] as List<dynamic>?)
            ?.map((dynamic t) => t.toString())
            .toList() ??
        <String>[];

    findings.add(ServiceHelpers.finding(
      investigationId: investigation.id,
      category: 'Email reputation',
      label: 'Reputation score',
      value: reputation,
      sourceName: displayName,
      sourceUrl: sourceUrl,
      note: suspicious
          ? 'Marked as suspicious — proceed with caution.'
          : 'Normal reputation score.',
    ));

    findings.add(ServiceHelpers.finding(
      investigationId: investigation.id,
      category: 'Email reputation',
      label: 'Suspicious',
      value: suspicious ? 'Yes' : 'No',
      sourceName: displayName,
      sourceUrl: sourceUrl,
    ));

    if (references > 0) {
      findings.add(ServiceHelpers.finding(
        investigationId: investigation.id,
        category: 'Email reputation',
        label: 'Data references',
        value: '$references reference(s) across breach datasets',
        sourceName: displayName,
        sourceUrl: sourceUrl,
      ));
    }

    for (final String tag in tags) {
      findings.add(ServiceHelpers.finding(
        investigationId: investigation.id,
        category: 'Email reputation',
        label: 'Tag',
        value: tag,
        sourceName: displayName,
        sourceUrl: sourceUrl,
      ));
    }

    final Map<String, dynamic>? details = body['details'] as Map<String, dynamic>?;
    if (details != null) {
      final List<String> profiles =
          (details['profiles'] as List<dynamic>?)
                  ?.map((dynamic p) => p.toString())
                  .where((String p) => p.isNotEmpty)
                  .toList() ??
              <String>[];
      for (final String profile in profiles) {
        findings.add(ServiceHelpers.finding(
          investigationId: investigation.id,
          category: 'Email reputation',
          label: 'Linked profile',
          value: profile,
          sourceName: displayName,
          sourceUrl: sourceUrl,
        ));
      }
    }

    if (findings.isEmpty) {
      findings.add(ServiceHelpers.finding(
        investigationId: investigation.id,
        category: 'Email reputation',
        label: 'No data',
        value: 'No reputation data found for this email.',
        sourceName: displayName,
        sourceUrl: sourceUrl,
        note: 'An empty result does not confirm or deny anything.',
      ));
    }

    return findings;
  }
}
