import 'dart:convert';

import 'package:http/http.dart' as http;

import '../app_config.dart';
import '../../models/finding.dart';
import '../../models/investigation.dart';
import 'osint_source_service.dart';
import 'service_helpers.dart';

class GitHubService implements OsintSourceService {
  GitHubService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  String get id => 'github';

  @override
  String get displayName => 'GitHub';

  @override
  bool supports(Investigation investigation) => true;

  Map<String, String> get _headers {
    final Map<String, String> headers = <String, String>{
      'Accept': 'application/vnd.github+json',
      'X-GitHub-Api-Version': '2022-11-28',
      'User-Agent': 'TrustMeBro-School-Project',
    };
    if (AppConfig.githubToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer ${AppConfig.githubToken}';
    }
    return headers;
  }

  @override
  Future<List<Finding>> search(Investigation investigation) async {
    final String query = investigation.username.trim().isNotEmpty
        ? investigation.username.trim()
        : investigation.targetName.trim();
    final Uri searchUri = Uri.https(
      'api.github.com',
      '/search/users',
      <String, String>{'q': query, 'per_page': '5'},
    );
    final http.Response searchResponse =
        await _client.get(searchUri, headers: _headers);
    if (searchResponse.statusCode == 403 || searchResponse.statusCode == 429) {
      throw Exception('GitHub request limit reached. Try again later.');
    }
    if (searchResponse.statusCode != 200) {
      throw Exception('GitHub search failed (${searchResponse.statusCode}).');
    }
    final Map<String, dynamic> body =
        jsonDecode(searchResponse.body) as Map<String, dynamic>;
    final List<dynamic> items = body['items'] as List<dynamic>? ?? <dynamic>[];
    final List<Finding> findings = <Finding>[];

    for (final dynamic rawItem in items.take(3)) {
      final Map<String, dynamic> item = rawItem as Map<String, dynamic>;
      final String login = item['login']?.toString() ?? '';
      if (login.isEmpty) continue;
      final Uri detailsUri = Uri.https('api.github.com', '/users/$login');
      final http.Response detailResponse =
          await _client.get(detailsUri, headers: _headers);
      final Map<String, dynamic> profile = detailResponse.statusCode == 200
          ? jsonDecode(detailResponse.body) as Map<String, dynamic>
          : item;
      final String profileUrl =
          profile['html_url']?.toString() ?? 'https://github.com/$login';
      findings.add(ServiceHelpers.finding(
        investigationId: investigation.id,
        category: 'Online presence',
        label: 'Possible GitHub profile',
        value: '@$login',
        sourceName: displayName,
        sourceUrl: profileUrl,
      ));
      _addIfPresent(findings, investigation, 'Public display name',
          profile['name'], profileUrl);
      _addIfPresent(findings, investigation, 'Public bio', profile['bio'],
          profileUrl);
      _addIfPresent(findings, investigation, 'Public location',
          profile['location'], profileUrl);
      _addIfPresent(findings, investigation, 'Public company',
          profile['company'], profileUrl);
      _addIfPresent(findings, investigation, 'Public website', profile['blog'],
          profileUrl);
      _addIfPresent(findings, investigation, 'Public repositories',
          profile['public_repos'], profileUrl);
      _addIfPresent(findings, investigation, 'Followers', profile['followers'],
          profileUrl);
      _addIfPresent(findings, investigation, 'Account created',
          profile['created_at'], profileUrl);
    }
    return findings;
  }

  void _addIfPresent(
    List<Finding> findings,
    Investigation investigation,
    String label,
    dynamic value,
    String sourceUrl,
  ) {
    if (value == null || value.toString().trim().isEmpty) return;
    findings.add(ServiceHelpers.finding(
      investigationId: investigation.id,
      category: 'GitHub profile',
      label: label,
      value: value.toString(),
      sourceName: displayName,
      sourceUrl: sourceUrl,
    ));
  }
}
