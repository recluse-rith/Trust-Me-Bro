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
    final List<String> usernames = _generateUsernames(investigation);
    if (usernames.isEmpty) return <Finding>[];

    final List<Finding> findings = <Finding>[];

    for (final String username in usernames) {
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
    }

    return findings;
  }

  List<String> _generateUsernames(Investigation investigation) {
    final Set<String> results = <String>{};

    if (investigation.username.trim().isNotEmpty) {
      results.add(investigation.username.trim());
    }

    final String name = investigation.targetName.trim().toLowerCase();
    if (name.isEmpty) return results.toList();

    final List<String> parts =
        name.split(RegExp(r'\s+')).where((String p) => p.isNotEmpty).toList();

    if (parts.length >= 2) {
      final String first = parts.first;
      final String last = parts.skip(1).join();
      results.add('$first$last');
      results.add('$first.$last');
      results.add('${first}_$last');
      results.add('$last.$first');
      results.add('$last$first');
    }

    results.add(name.replaceAll(' ', ''));
    results.add(name.replaceAll(' ', '.'));

    return results.take(3).toList();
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
  _Platform(name: 'LinkedIn', url: 'https://linkedin.com/in/{username}'),
  _Platform(name: 'X (Twitter)', url: 'https://x.com/{username}'),
  _Platform(name: 'TikTok', url: 'https://tiktok.com/@{username}'),
  _Platform(name: 'YouTube', url: 'https://youtube.com/@{username}'),
  _Platform(name: 'Reddit', url: 'https://reddit.com/user/{username}'),
  _Platform(name: 'Telegram', url: 'https://t.me/{username}'),
  _Platform(name: 'Pinterest', url: 'https://pinterest.com/{username}'),
  _Platform(name: 'Snapchat', url: 'https://snapchat.com/add/{username}'),
  _Platform(name: 'Medium', url: 'https://medium.com/@{username}'),
  _Platform(name: 'Threads', url: 'https://threads.net/@{username}'),
];
