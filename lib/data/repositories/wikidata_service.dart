import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/finding.dart';
import '../../models/investigation.dart';
import 'osint_source_service.dart';
import 'service_helpers.dart';

class WikidataService implements OsintSourceService {
  WikidataService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  @override
  String get id => 'wikidata';

  @override
  String get displayName => 'Wikidata';

  @override
  bool supports(Investigation investigation) => true;

  static const Map<String, String> _propertyLabels = <String, String>{
    'P569': 'Date of birth',
    'P19': 'Place of birth',
    'P20': 'Place of death',
    'P551': 'Residence',
    'P172': 'Ethnic group',
    'P22': 'Father',
    'P25': 'Mother',
    'P26': 'Spouse',
    'P40': 'Child',
    'P3373': 'Sibling',
    'P69': 'Education',
    'P106': 'Occupation',
    'P512': 'Academic degree',
    'P1416': 'Award received',
    'P27': 'Country of citizenship',
    'P102': 'Political party',
    'P103': 'Native language',
    'P937': 'Work location',
    'P66': 'Ancestral home',
    'P53': 'Family',
    'P410': 'Military rank',
    'P241': 'Military branch',
    'P119': 'Place of death',
    'P509': 'Cause of death',
    'P856': 'Official website',
    'P18': 'Image',
    'P1853': 'Blood type',
    'P1559': 'Name in native language',
    'P1477': 'Birth name',
    'P742': 'Pseudonym',
    'P1412': 'Languages spoken',
    'P108': 'Employer',
    'P185': 'Doctoral student',
    'P802': 'Student',
    'P166': 'Award received',
    'P1344': 'Participant in',
    'P2048': 'Height',
    'P2067': 'Weight',
    'P1153': 'Net worth',
    'P413': 'Position played',
    'P54': 'Member of sports team',
    'P641': 'Sport',
    'P286': 'Coach',
    'P800': 'Notable work',
    'P1449': 'Nickname',
    'P1813': 'Short name',
    'P2002': 'X (Twitter)',
    'P2003': 'Instagram',
    'P2013': 'Facebook',
    'P1875': 'YouTube channel',
    'P1350': 'Number of children',
    'P2359': 'Criminal charge',
    'P1448': 'Official name',
    'P39': 'Position held',
    'P1417': 'Encyclopaedia Britannica',
    'P101': 'Field of work',
    'P97': 'Noble title',
    'P488': 'Chairperson',
    'P1309': 'Honorific prefix',
    'P3716': 'Social classification',
    'P8410': 'Home venue',
    'P4531': 'Draft round',
    'P6547': 'Career plus-minus rating',
    'P11140': 'Nominated for',
    'P1283': 'IMDb',
    'P5008': 'List of works',
    'P2378': 'Issuer of securities',
    'P646': 'Freebase ID',
    'P213': 'ISNI',
  };

  static const List<String> _interestingProperties = <String>[
    'P569', 'P19', 'P172', 'P22', 'P25', 'P26', 'P40', 'P3373',
    'P69', 'P106', 'P27', 'P102', 'P551', 'P410', 'P241',
    'P856', 'P103', 'P66', 'P512', 'P1416', 'P1559', 'P742',
    'P1477', 'P108', 'P1412', 'P166', 'P937', 'P509',
    'P119', 'P18', 'P1853', 'P1344', 'P2048', 'P2067', 'P1153',
    'P413', 'P54', 'P641', 'P286', 'P800', 'P1449',
    'P1813', 'P2002', 'P2003', 'P2013', 'P1875', 'P1350',
    'P2359', 'P1448', 'P39', 'P1417', 'P101', 'P97',
    'P488', 'P1309', 'P3716', 'P8410', 'P4531', 'P6547',
    'P11140', 'P1283', 'P5008', 'P2378', 'P646', 'P213',
  ];

  @override
  Future<List<Finding>> search(Investigation investigation) async {
    final String name = investigation.targetName.trim();
    if (name.isEmpty) return <Finding>[];

    final List<String> entityIds = await _searchEntities(name);
    if (entityIds.isEmpty) return <Finding>[];

    final List<Finding> findings = <Finding>[];
    final Set<String> seen = <String>{};

    for (final String entityId in entityIds.take(2)) {
      final String entityUrl = 'https://www.wikidata.org/wiki/$entityId';

      findings.add(ServiceHelpers.finding(
        investigationId: investigation.id,
        category: 'Public entity',
        label: 'Wikidata entry',
        value: entityId,
        sourceName: displayName,
        sourceUrl: entityUrl,
      ));

      final Map<String, dynamic>? entityData = await _fetchEntity(entityId);
      if (entityData == null) continue;

      final Map<String, dynamic>? claims =
          entityData['claims'] as Map<String, dynamic>?;
      if (claims == null) continue;

      final Set<String> valueIds = <String>{};
      final Map<String, List<Map<String, String>>> parsed =
          <String, List<Map<String, String>>>{};

      for (final String propId in _interestingProperties) {
        final List<dynamic>? propClaims =
            claims[propId] as List<dynamic>?;
        if (propClaims == null || propClaims.isEmpty) continue;

        final List<Map<String, String>> values = <Map<String, String>>[];

        for (final dynamic claim in propClaims) {
          final Map<String, dynamic> claimMap = claim as Map<String, dynamic>;
          final Map<String, dynamic>? mainsnak =
              claimMap['mainsnak'] as Map<String, dynamic>?;
          if (mainsnak == null) continue;

          final String? value = _extractValue(mainsnak, propId);
          if (value != null) {
            final String snakType =
                mainsnak['snaktype']?.toString() ?? '';
            if (snakType == 'value') {
              final Map<String, dynamic>? datavalue =
                  mainsnak['datavalue'] as Map<String, dynamic>?;
              final Map<String, dynamic>? valObj =
                  datavalue?['value'] as Map<String, dynamic>?;
              final String? type = valObj?['type']?.toString();
              if (datavalue?['type'] == 'wikibase-entityid' ||
                  type == 'wikibase-entityid') {
                valueIds.add(value);
              }
            }
            values.add(<String, String>{
              'value': value,
              'qualifiers': _formatQualifiers(
                  claimMap['qualifiers'] as Map<String, dynamic>?),
            });
          }
        }

        if (values.isNotEmpty) {
          parsed[propId] = values;
        }
      }

      if (valueIds.isNotEmpty) {
        final Map<String, String> resolved =
            await _resolveLabels(valueIds.toList());
        for (final String propId in parsed.keys) {
          final List<Map<String, String>> values = parsed[propId]!;
          for (int i = 0; i < values.length; i++) {
            final String raw = values[i]['value'] ?? '';
            final String? resolvedLabel = resolved[raw];
            if (resolvedLabel != null) {
              values[i]['value'] = resolvedLabel;
            }
          }
        }
      }

      for (final String propId in parsed.keys) {
        final List<Map<String, String>> values = parsed[propId]!;
        final String label = _propertyLabels[propId] ?? propId;
        final String display = values.map((Map<String, String> v) {
          final String val = v['value'] ?? '';
          final String q = v['qualifiers'] ?? '';
          return q.isEmpty ? val : '$val ($q)';
        }).join(', ');

        if (display.isEmpty) continue;
        if (_isUselessValue(display)) continue;
        final String dedupKey = '$label|$display'.toLowerCase();
        if (!seen.add(dedupKey)) continue;

        findings.add(ServiceHelpers.finding(
          investigationId: investigation.id,
          category: 'Reference details',
          label: label,
          value: display,
          sourceName: displayName,
          sourceUrl: entityUrl,
        ));
      }
    }

    return findings;
  }

  static bool _isUselessValue(String value) {
    final String v = value.toLowerCase().trim();
    if (v.isEmpty) return true;
    if (v == 'human' || v == 'male' || v == 'female') return true;
    if (RegExp(r'^(q\d+)$').hasMatch(v)) return true;
    return false;
  }

  Future<List<String>> _searchEntities(String query) async {
    final Uri uri = Uri.https('www.wikidata.org', '/w/api.php', <String, String>{
      'action': 'wbsearchentities',
      'search': query,
      'language': 'en',
      'uselang': 'en',
      'format': 'json',
      'limit': '3',
    });
    try {
      final http.Response response = await _client.get(uri, headers: <String, String>{
        'User-Agent': 'TrustMeBro-School-Project/1.0',
      });
      if (response.statusCode != 200) return <String>[];
      final Map<String, dynamic> body =
          jsonDecode(response.body) as Map<String, dynamic>;
      final List<dynamic> results =
          body['search'] as List<dynamic>? ?? <dynamic>[];
      return results
          .map((dynamic r) => (r as Map<String, dynamic>)['id']?.toString() ?? '')
          .where((String id) => id.isNotEmpty)
          .toList();
    } catch (_) {
      return <String>[];
    }
  }

  Future<Map<String, dynamic>?> _fetchEntity(String entityId) async {
    final Uri uri = Uri.https('www.wikidata.org', '/wiki/Special:EntityData/$entityId.json');
    try {
      final http.Response response = await _client.get(uri, headers: <String, String>{
        'User-Agent': 'TrustMeBro-School-Project/1.0',
      });
      if (response.statusCode != 200) return null;
      final Map<String, dynamic> body =
          jsonDecode(response.body) as Map<String, dynamic>;
      final Map<String, dynamic>? entities =
          body['entities'] as Map<String, dynamic>?;
      return entities?[entityId] as Map<String, dynamic>?;
    } catch (_) {
      return null;
    }
  }

  String? _extractValue(Map<String, dynamic> mainsnak, [String? propId]) {
    final Map<String, dynamic>? datavalue =
        mainsnak['datavalue'] as Map<String, dynamic>?;
    if (datavalue == null) return null;
    final String type = datavalue['type']?.toString() ?? '';
    final dynamic value = datavalue['value'];

    if (propId == 'P18') {
      final String filename = value?.toString() ?? '';
      if (filename.isEmpty) return null;
      return 'https://commons.wikimedia.org/wiki/Special:Redirect/file/${filename.replaceAll(' ', '_')}';
    }
    if (value == null) return null;

    if (type == 'string') return value.toString();
    if (type == 'monolingualtext') {
      final Map<String, dynamic>? valMap = value as Map<String, dynamic>?;
      return valMap?['text']?.toString() ?? value.toString();
    }
    if (type == 'quantity') {
      final Map<String, dynamic> valMap = value as Map<String, dynamic>;
      final String amount = valMap['amount']?.toString() ?? '';
      final String unit = valMap['unit']?.toString() ?? '';
      if (unit.isNotEmpty && unit != '1') {
        final String unitLabel = _shortUnit(unit);
        return unitLabel.isNotEmpty ? '$amount $unitLabel' : amount;
      }
      return amount;
    }
    if (type == 'time') {
      final Map<String, dynamic> valMap = value as Map<String, dynamic>;
      final String time = valMap['time']?.toString() ?? '';
      final int precision = (valMap['precision'] as int?) ?? 0;
      return _formatTime(time, precision);
    }
    if (type == 'wikibase-entityid') {
      if (value is Map) {
        final dynamic id = (value as Map<String, dynamic>)['id'];
        if (id is String && id.isNotEmpty) return id;
      }
      return value.toString();
    }
    if (type == 'commonsMedia') return value.toString();
    if (value is Map) return value.toString();
    return value.toString();
  }

  String _formatTime(String time, int precision) {
    if (time.isEmpty) return '';
    final String cleaned = time.replaceFirst(RegExp(r'^\+'), '');
    if (precision >= 11) {
      return cleaned.split('T').first;
    }
    if (precision == 10) {
      try {
        final DateTime dt = DateTime.parse(cleaned.split('T').first);
        return dt.year.toString();
      } catch (_) {
        return cleaned.split('-').first;
      }
    }
    return cleaned.split('T').first;
  }

  String _shortUnit(String unit) {
    final Map<String, String> known = <String, String>{
      'http://www.wikidata.org/entity/Q11570': 'km',
      'http://www.wikidata.org/entity/Q828224': 'km²',
      'http://www.wikidata.org/entity/Q712226': 'm',
    };
    return known[unit] ?? '';
  }

  String _formatQualifiers(Map<String, dynamic>? qualifiers) {
    if (qualifiers == null || qualifiers.isEmpty) return '';
    final List<String> parts = <String>[];
    for (final String propId in qualifiers.keys) {
      final List<dynamic>? values = qualifiers[propId] as List<dynamic>?;
      if (values == null || values.isEmpty) continue;
      final String label = _propertyLabels[propId] ?? propId;
      for (final dynamic v in values) {
        final String? val =
            _extractValue(v as Map<String, dynamic>? ?? <String, dynamic>{});
        if (val != null && val.isNotEmpty) {
          parts.add('$label: $val');
        }
      }
    }
    return parts.join('; ');
  }

  Future<Map<String, String>> _resolveLabels(List<String> entityIds) async {
    if (entityIds.isEmpty) return <String, String>{};
    final Map<String, String> result = <String, String>{};

    for (int i = 0; i < entityIds.length; i += 50) {
      final int end = (i + 50 > entityIds.length) ? entityIds.length : i + 50;
      final List<String> batch = entityIds.sublist(i, end);
      final Uri uri = Uri.https('www.wikidata.org', '/w/api.php', <String, String>{
        'action': 'wbgetentities',
        'ids': batch.join('|'),
        'props': 'labels',
        'languages': 'en',
        'format': 'json',
      });
      try {
        final http.Response response = await _client.get(uri, headers: <String, String>{
          'User-Agent': 'TrustMeBro-School-Project/1.0',
        });
        if (response.statusCode == 200) {
          final Map<String, dynamic> body =
              jsonDecode(response.body) as Map<String, dynamic>;
          final Map<String, dynamic>? entities =
              body['entities'] as Map<String, dynamic>?;
          if (entities != null) {
            for (final String id in batch) {
              final Map<String, dynamic>? entity =
                  entities[id] as Map<String, dynamic>?;
              if (entity == null) continue;
              final Map<String, dynamic>? labels =
                  entity['labels'] as Map<String, dynamic>?;
              final Map<String, dynamic>? enLabel =
                  labels?['en'] as Map<String, dynamic>?;
              result[id] = enLabel?['value']?.toString() ?? id;
            }
          }
        }
      } catch (_) {}
    }
    return result;
  }
}
