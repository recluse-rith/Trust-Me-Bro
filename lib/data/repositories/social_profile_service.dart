import '../../models/finding.dart';
import '../../models/investigation.dart';
import 'osint_source_service.dart';
import 'service_helpers.dart';

class SocialProfileService implements OsintSourceService {
  @override
  String get id => 'social';

  @override
  String get displayName => 'Social Profiles';

  @override
  bool supports(Investigation investigation) =>
      investigation.username.trim().isNotEmpty ||
      investigation.targetName.trim().isNotEmpty;

  @override
  Future<List<Finding>> search(Investigation investigation) async {
    final String username = investigation.username.trim();
    if (username.isEmpty) return <Finding>[];

    final List<Finding> findings = <Finding>[];

    for (final _Platform platform in _platforms) {
      final String url = platform.url.replaceAll('{username}', username);
      findings.add(ServiceHelpers.finding(
        investigationId: investigation.id,
        category: 'Possible profile',
        label: platform.name,
        value: username,
        sourceName: displayName,
        sourceUrl: url,
        note: 'Unverified — tap to open in browser.',
      ));
    }

    return findings;
  }
}

class _Platform {
  const _Platform({required this.name, required this.url});

  final String name;
  final String url;
}

const List<_Platform> _platforms = <_Platform>[
  _Platform(name: 'Facebook', url: 'https://facebook.com/{username}'),
  _Platform(name: 'Instagram', url: 'https://instagram.com/{username}'),
  _Platform(name: 'X (Twitter)', url: 'https://x.com/{username}'),
  _Platform(name: 'LinkedIn', url: 'https://linkedin.com/in/{username}'),
  _Platform(name: 'YouTube', url: 'https://youtube.com/@{username}'),
];
