import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/finding.dart';
import '../../models/investigation.dart';
import 'photo_widget.dart';

class ProfileSummary extends StatefulWidget {
  const ProfileSummary({
    required this.investigation,
    required this.findings,
    required this.onEditField,
    required this.onAddField,
    required this.onPickPhoto,
    super.key,
  });

  final Investigation investigation;
  final List<Finding> findings;
  final void Function(String label, String currentValue) onEditField;
  final VoidCallback onAddField;
  final VoidCallback onPickPhoto;

  @override
  State<ProfileSummary> createState() => _ProfileSummaryState();
}

class _ProfileSummaryState extends State<ProfileSummary> {
  bool _summaryExpanded = false;

  static const List<String> _fieldKeys = <String>[
    'Summary',
    'Full Name',
    'Username / Handle',
    'Email Address',
    'Phone Number',
    'Physical Address',
    'Date of Birth',
    'Nationality',
    'Ethnicity',
    'Spouse',
    'Children',
    'Occupation / Job Title',
    'Company / Employer',
    'Education',
    'Website / Blog',
    'Domain(s)',
    'IP Address',
    'Vehicle Info',
    'Relationships / Associates',
    'Public Records',
    'Financial Info',
    'Notes',
  ];

  String _toSocialUrl(String host, String value) {
    final String v = value.trim();
    if (v.startsWith('http')) return v;
    final String clean = v.startsWith('@') ? v.substring(1) : v;
    return 'https://$host/$clean';
  }

  Map<String, String> _buildSocialMedia() {
    final Map<String, String> social = <String, String>{};
    for (final Finding f in widget.findings) {
      if (f.category == 'Possible profile') {
        final String url = f.sourceUrl.isNotEmpty ? f.sourceUrl : f.value;
        social[f.label] = url;
      }
      if (f.category == 'Reference details') {
        final String lower = f.label.toLowerCase();
        final String v = f.value;
        if (lower.contains('twitter') || lower.contains('x (twitter)')) {
          social['X (Twitter)'] = _toSocialUrl('x.com', v);
        } else if (lower.contains('instagram')) {
          social['Instagram'] = _toSocialUrl('instagram.com', v);
        } else if (lower.contains('facebook')) {
          social['Facebook'] = _toSocialUrl('facebook.com', v);
        } else if (lower.contains('youtube')) {
          social['YouTube'] = v.startsWith('http') ? v
              : v.startsWith('@') ? 'https://youtube.com/$v'
              : 'https://youtube.com/channel/$v';
        } else if (lower.contains('linkedin')) {
          social['LinkedIn'] = _toSocialUrl('linkedin.com/in', v);
        } else if (lower.contains('tiktok')) {
          social['TikTok'] = _toSocialUrl('tiktok.com/@', v);
        } else if (lower.contains('telegram')) {
          social['Telegram'] = _toSocialUrl('t.me', v);
        } else if (lower.contains('reddit')) {
          social['Reddit'] = _toSocialUrl('reddit.com/user', v);
        }
      }
    }
    return social;
  }

  Map<String, String> _buildValues() {
    final Map<String, String> result = <String, String>{};
    final Map<String, String> overrides =
        widget.investigation.customProfile ?? <String, String>{};

    void setVal(String key, String value) {
      if (value.trim().isEmpty) return;
      result[key] = overrides[key] ?? value.trim();
    }

    setVal('Full Name', widget.investigation.targetName);
    setVal('Username / Handle', widget.investigation.username);
    setVal('Email Address', widget.investigation.email);
    setVal('Occupation / Job Title', widget.investigation.occupation);
    setVal('Company / Employer', widget.investigation.company);
    setVal('Website / Blog', widget.investigation.website);
    setVal('Domain(s)', widget.investigation.domain);

    final String location = <String>[
      widget.investigation.city,
      widget.investigation.country
    ].where((String v) => v.isNotEmpty).join(', ');
    if (location.isNotEmpty) setVal('Physical Address', location);

    for (final Finding f in widget.findings) {
      if (f.category == 'Reference summary') {
        final String existing = result['Summary'] ?? '';
        if (existing.isEmpty) {
          setVal('Summary', '${f.label}: ${f.value}');
        } else if (!existing.contains(f.value)) {
          result['Summary'] = '$existing\n${f.label}: ${f.value}';
        }
      }
      if (f.category == 'Reference details') {
        final String lower = f.label.toLowerCase();
        if (f.value.contains('after:') && f.value.contains('before:')) continue;
        if (lower.contains('born') || lower.contains('date of birth')) {
          final RegExp datePattern = RegExp(r'([A-Z][a-z]+ \d{1,2},? \d{4})');
          final Match? dateMatch = datePattern.firstMatch(f.value);
          if (dateMatch != null) {
            setVal('Date of Birth', dateMatch.group(1)!);
          } else {
            setVal('Date of Birth', f.value);
          }
        } else if (lower.contains('country of citizenship') ||
            lower.contains('nationality')) {
          setVal('Nationality', f.value);
        } else if (lower.contains('ethnic') || lower.contains('ethnicity')) {
          setVal('Ethnicity', f.value);
        } else if (lower.contains('spouse') || lower.contains('partner') ||
            lower.contains('husband') || lower.contains('wife')) {
          setVal('Spouse', f.value);
        } else if (lower.contains('child') || lower.contains('children')) {
          setVal('Children', f.value);
        } else if (lower.contains('phone') || lower.contains('telephone') ||
            lower.contains('mobile')) {
          setVal('Phone Number', f.value);
        } else if (lower.contains('address') || lower.contains('residence') ||
            lower.contains('home') || lower.contains('location') ||
            lower.contains('grew up')) {
          setVal('Physical Address', f.value);
        } else if (lower.contains('website') || lower.contains('blog') ||
            lower.contains('home page') || lower.contains('site')) {
          setVal('Website / Blog', f.value);
        } else if (lower.contains('occupation') || lower.contains('profession') ||
            lower.contains('job')) {
          setVal('Occupation / Job Title', f.value);
        } else if (lower.contains('organization') || lower.contains('company') ||
            lower.contains('employer') || lower.contains('work')) {
          setVal('Company / Employer', f.value);
        } else if (lower.contains('education') || lower.contains('alma mater') ||
            lower.contains('school') || lower.contains('university') ||
            lower.contains('studied') || lower.contains('degree')) {
          setVal('Education', f.value);
        } else if (lower.contains('parent') || lower.contains('sibling') ||
            lower.contains('brother') || lower.contains('sister')) {
          setVal('Relationships / Associates', f.value);
        } else if (lower.contains('height') || lower.contains('cm') ||
            lower.contains('weight') || lower.contains('kg') ||
            lower.contains('sport') || lower.contains('position played') ||
            lower.contains('member of') || lower.contains('team') ||
            lower.contains('award') || lower.contains('honour') ||
            lower.contains('prize') || lower.contains('nickname') ||
            lower.contains('alias') || lower.contains('pseudonym') ||
            lower.contains('also known') || lower.contains('net worth') ||
            lower.contains('networth') || lower.contains('notable work') ||
            lower.contains('works')) {
          final String existing = result['Notes'] ?? '';
          if (existing.isEmpty) {
            setVal('Notes', '${f.label}: ${f.value}');
          } else if (!existing.contains(f.value)) {
            result['Notes'] = '$existing\n${f.label}: ${f.value}';
          }
        }
      }
    }

    for (final String key in _fieldKeys) {
      if (!result.containsKey(key) &&
          overrides.containsKey(key) &&
          overrides[key]!.trim().isNotEmpty) {
        result[key] = overrides[key]!.trim();
      }
    }

    for (final String key in overrides.keys) {
      if (!_fieldKeys.contains(key) &&
          key != '_photo' &&
          overrides[key]!.trim().isNotEmpty) {
        result[key] = overrides[key]!.trim();
      }
    }

    return result;
  }

  String? _resolvePhotoUrl(Map<String, String> values) {
    final Map<String, String> overrides =
        widget.investigation.customProfile ?? <String, String>{};
    String? url = overrides['_photo_url'];
    if (url == null || url.isEmpty) url = values['_photo_url'];
    if (url == null || url.isEmpty) {
      for (final Finding f in widget.findings) {
        if ((f.category == 'Profile' && f.label == 'Photo URL') ||
            (f.category == 'Reference details' && f.label == 'Image')) {
          final String v = f.value.trim();
          if (v.isNotEmpty) {
            url = v;
            break;
          }
        }
      }
    }
    if (url != null && url.startsWith('/')) {
      url = 'https://duckduckgo.com$url';
    }
    return url;
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, String> values = _buildValues();
    final Map<String, String> social = _buildSocialMedia();
    final Map<String, String> overrides =
        widget.investigation.customProfile ?? <String, String>{};
    final List<String> customKeys = overrides.keys
        .where((String k) =>
            !_fieldKeys.contains(k) &&
            k != '_photo' &&
            (values[k]?.isNotEmpty ?? false))
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: GestureDetector(
                onTap: widget.onPickPhoto,
                child: Stack(
                  children: <Widget>[
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        shape: BoxShape.circle,
                      ),
                      child: PhotoWidget(
                        photoUrl: _resolvePhotoUrl(values),
                        photoB64:
                            (widget.investigation.customProfile ?? <String,
                                String>{})['_photo'],
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.edit,
                            size: 16,
                            color:
                                Theme.of(context).colorScheme.onPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                const Icon(Icons.person, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Profile summary',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ],
            ),
            const Divider(height: 24),
            ..._fieldKeys.map((String label) {
              if (label == 'Social Media Profiles') {
                return _buildSocialMediaSection(social);
              }
              if (label == 'Summary') {
                return _buildSummarySection(values['Summary'] ?? '');
              }
              if (!values.containsKey(label)) return const SizedBox.shrink();
              final String value = values[label]!;
              return _buildFieldRow(
                label,
                value,
                false,
                value,
              );
            }),
            if (customKeys.isNotEmpty) const Divider(height: 8),
            for (final String label in customKeys) ...[
              _buildFieldRow(label, values[label] ?? '', false, values[label] ?? ''),
            ],
            if (customKeys.isNotEmpty) const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: widget.onAddField,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add field'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummarySection(String summary) {
    if (summary.isEmpty) {
      return _buildFieldRow('Summary', '-----', true, '');
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Summary',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            summary,
            maxLines: _summaryExpanded ? null : 2,
            overflow: _summaryExpanded ? null : TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (summary.length > 100)
            TextButton(
              onPressed: () => setState(() => _summaryExpanded = !_summaryExpanded),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: Text(_summaryExpanded ? 'See less' : 'See more'),
            ),
        ],
      ),
    );
  }

  Widget _buildSocialMediaSection(Map<String, String> social) {
    if (social.isEmpty) {
      return _buildFieldRow('Social Media Profiles', '-----', true, '');
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Social Media Profiles',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: social.entries.map((MapEntry<String, String> entry) {
              return ActionChip(
                avatar: Icon(_socialIcon(entry.key), size: 18),
                label: Text(entry.key),
                onPressed: () => _openUrl(entry.value),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldRow(
      String label, String value, bool isEmpty, String editValue) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SelectableText(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: isEmpty
                        ? Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.35)
                        : null,
                    fontStyle: isEmpty ? FontStyle.italic : FontStyle.normal,
                  ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 16),
            onPressed: () => widget.onEditField(label, editValue),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  IconData _socialIcon(String platform) {
    final String lower = platform.toLowerCase();
    if (lower.contains('facebook')) return Icons.facebook;
    if (lower.contains('instagram') || lower.contains('threads')) return Icons.camera_alt_outlined;
    if (lower.contains('x (twitter)') || lower.contains('twitter')) return Icons.alternate_email;
    if (lower.contains('linkedin')) return Icons.work_outline;
    if (lower.contains('youtube')) return Icons.play_circle_outline;
    if (lower.contains('tiktok')) return Icons.music_note;
    if (lower.contains('telegram')) return Icons.send;
    if (lower.contains('reddit')) return Icons.forum_outlined;
    if (lower.contains('pinterest') || lower.contains('snapchat')) return Icons.image_outlined;
    return Icons.link;
  }

  Future<void> _openUrl(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }
}
