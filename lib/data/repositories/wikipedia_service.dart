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
      findings.addAll(await _fetchInfobox(key, investigation.id));
    }
    return findings;
  }

  Future<List<Finding>> _fetchInfobox(String pageKey, String investigationId) async {
    final List<Finding> findings = <Finding>[];
    try {
      final Uri uri = Uri.https('en.wikipedia.org', '/w/api.php', <String, String>{
        'action': 'parse',
        'page': pageKey,
        'prop': 'text|images',
        'section': '0',
        'format': 'json',
        'redirects': '1',
      });
      final http.Response response = await _client.get(uri, headers: <String, String>{
        'User-Agent': 'TrustMeBro-School-Project/1.0',
      });
      if (response.statusCode != 200) return findings;
      final Map<String, dynamic> body = jsonDecode(response.body) as Map<String, dynamic>;
      final Map<String, dynamic>? parse = body['parse'] as Map<String, dynamic>?;
      if (parse == null) return findings;
      final Map<String, dynamic>? text = parse['text'] as Map<String, dynamic>?;
      final String html = text?['*']?.toString() ?? '';
      if (html.isEmpty) return findings;

      final RegExp infoboxRegex = RegExp(
        r'<tr[^>]*>.*?<th[^>]*>\s*<td[^>]*class="[^"]*sidebar-label[^"]*"[^>]*>(.*?)</td>\s*<td[^>]*class="[^"]*sidebar-content[^"]*"[^>]*>\s*(.*?)\s*</td>.*?</tr>',
        dotAll: true,
        caseSensitive: false,
      );

      final RegExp simpleRegex = RegExp(
        r'<tr[^>]*>.*?<th[^>]*class="[^"]*infobox-label[^"]*"[^>]*>\s*(.*?)\s*</th>\s*<td[^>]*class="[^"]*infobox-data[^"]*"[^>]*>\s*(.*?)\s*</td>.*?</tr>',
        dotAll: true,
        caseSensitive: false,
      );

      for (final RegExpMatch match in simpleRegex.allMatches(html)) {
        final String label = ServiceHelpers.stripHtml(match.group(1)?.trim() ?? '');
        String value = ServiceHelpers.stripHtml(match.group(2)?.trim() ?? '');
        value = value.replaceAll(RegExp(r'\s+'), ' ').trim();
        if (label.isNotEmpty && value.isNotEmpty) {
          findings.add(ServiceHelpers.finding(
            investigationId: investigationId,
            category: 'Reference details',
            label: label,
            value: value,
            sourceName: displayName,
            sourceUrl: 'https://en.wikipedia.org/wiki/${Uri.encodeComponent(pageKey)}',
          ));
        }
      }

      if (findings.isEmpty) {
        for (final RegExpMatch match in infoboxRegex.allMatches(html)) {
          final String label = ServiceHelpers.stripHtml(match.group(1)?.trim() ?? '');
          String value = ServiceHelpers.stripHtml(match.group(2)?.trim() ?? '');
          value = value.replaceAll(RegExp(r'\s+'), ' ').trim();
          if (label.isNotEmpty && value.isNotEmpty) {
            findings.add(ServiceHelpers.finding(
              investigationId: investigationId,
              category: 'Reference details',
              label: label,
              value: value,
              sourceName: displayName,
              sourceUrl: 'https://en.wikipedia.org/wiki/${Uri.encodeComponent(pageKey)}',
            ));
          }
        }
      }

      final List<dynamic>? images = parse['images'] as List<dynamic>?;
      if (images != null && images.isNotEmpty) {
        for (final dynamic img in images) {
          final String imgName = img?.toString() ?? '';
          if (imgName.isNotEmpty && !imgName.toLowerCase().contains('.svg')) {
            final String imgUrl = 'https://en.wikipedia.org/wiki/Special:Redirect/file/${Uri.encodeComponent(imgName.replaceAll(' ', '_'))}';
            findings.add(ServiceHelpers.finding(
              investigationId: investigationId,
              category: 'Profile',
              label: 'Image',
              value: imgUrl,
              sourceName: displayName,
              sourceUrl: 'https://en.wikipedia.org/wiki/${Uri.encodeComponent(pageKey)}',
            ));
            break;
          }
        }
      }
    } catch (_) {}
    return findings;
  }
}
