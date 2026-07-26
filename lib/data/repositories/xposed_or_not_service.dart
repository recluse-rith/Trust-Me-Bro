import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/finding.dart';
import '../../models/investigation.dart';
import 'osint_source_service.dart';
import 'service_helpers.dart';

class XposedOrNotService implements OsintSourceService {
  XposedOrNotService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  String get id => 'xposedornot';

  @override
  String get displayName => 'XposedOrNot Breach Check';

  @override
  bool supports(Investigation investigation) =>
      investigation.email.trim().isNotEmpty;

  @override
  Future<List<Finding>> search(Investigation investigation) async {
    final String email = investigation.email.trim();
    if (email.isEmpty) return <Finding>[];

    final Uri uri = Uri.https(
      'api.xposedornot.com',
      '/v1/check-email/$email',
    );
    final http.Response response = await _client.get(uri, headers: <String, String>{
      'User-Agent': 'TrustMeBro-School-Project/1.0',
      'Accept': 'application/json',
    });

    if (response.statusCode == 404) {
      return <Finding>[];
    }
    if (response.statusCode != 200) {
      throw Exception('XposedOrNot check failed (${response.statusCode}).');
    }

    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;
    final List<Finding> findings = <Finding>[];

    final int totalBreaches = body['total_breaches'] is int
        ? body['total_breaches'] as int
        : 0;
    if (totalBreaches == 0) {
      findings.add(ServiceHelpers.finding(
        investigationId: investigation.id,
        category: 'Breach check',
        label: 'Email breach status',
        value: 'No public breaches found for this email.',
        sourceName: displayName,
        sourceUrl: 'https://xposedornot.com',
        note: 'Not finding a record does not guarantee safety.',
      ));
      return findings;
    }

    final List<dynamic> breaches = body['breaches'] is List
        ? body['breaches'] as List<dynamic>
        : <dynamic>[];
    final List<dynamic> sources = body['sources'] is List
        ? body['sources'] as List<dynamic>
        : <dynamic>[];

    findings.add(ServiceHelpers.finding(
      investigationId: investigation.id,
      category: 'Breach check',
      label: 'Exposed in data breaches',
      value: '$totalBreaches breach(es) found',
      sourceName: displayName,
      sourceUrl: 'https://xposedornot.com',
      note: 'Email appears in known breach databases.',
    ));

    for (final dynamic raw in breaches) {
      final Map<String, dynamic> breach = raw as Map<String, dynamic>;
      final String name = breach['name']?.toString() ?? 'Unknown';
      final String domain = breach['domain']?.toString() ?? '';
      final String date = breach['date']?.toString() ?? '';
      final String desc = breach['description']?.toString() ?? '';
      final String value = domain.isNotEmpty ? '$name ($domain)' : name;

      findings.add(ServiceHelpers.finding(
        investigationId: investigation.id,
        category: 'Data breach',
        label: date.isNotEmpty ? 'Breach: $date' : 'Breach entry',
        value: value,
        sourceName: displayName,
        sourceUrl: 'https://xposedornot.com',
        note: desc.isNotEmpty ? desc : 'Email appeared in this breach.',
      ));
    }

    for (final dynamic raw in sources) {
      final Map<String, dynamic> source = raw as Map<String, dynamic>;
      final String sourceName = source['name']?.toString() ?? 'Unknown';
      final int count = source['count'] is int ? source['count'] as int : 0;
      if (count == 0) continue;
      findings.add(ServiceHelpers.finding(
        investigationId: investigation.id,
        category: 'Data breach',
        label: 'Source: $sourceName',
        value: '$count record(s)',
        sourceName: displayName,
        sourceUrl: 'https://xposedornot.com',
      ));
    }

    return findings;
  }
}
