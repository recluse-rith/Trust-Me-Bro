import 'package:flutter/material.dart';

import '../../models/finding.dart';
import '../../models/investigation.dart';
import 'photo_widget.dart';

class ProfileSummary extends StatelessWidget {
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

  static const List<String> _fieldKeys = <String>[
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
    'Social Media Profiles',
    'Domain(s)',
    'IP Address',
    'Vehicle Info',
    'Relationships / Associates',
    'Public Records',
    'Financial Info',
    'Notes',
  ];

  @override
  Widget build(BuildContext context) {
    final Map<String, String> values = _buildValues();
    final Map<String, String> overrides =
        investigation.customProfile ?? <String, String>{};
    final List<String> customKeys = overrides.keys
        .where((String k) => !_fieldKeys.contains(k) && k != '_photo' && (values[k]?.isNotEmpty ?? false))
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: GestureDetector(
                onTap: onPickPhoto,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                  ),
                  child: PhotoWidget(
                    photoUrl: _resolvePhotoUrl(values),
                    photoB64: (investigation.customProfile ?? <String, String>{})['_photo'],
                  ),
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
              final String value = values[label] ?? '-----';
              final bool isEmpty = value == '-----';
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
                              fontStyle:
                                  isEmpty ? FontStyle.italic : FontStyle.normal,
                            ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      onPressed: () =>
                          onEditField(label, isEmpty ? '' : value),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              );
            }),
            if (customKeys.isNotEmpty) const Divider(height: 8),
            for (final String label in customKeys) ...[
              Padding(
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
                        values[label] ?? '',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      onPressed: () => onEditField(label, values[label] ?? ''),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
            ],
            if (customKeys.isNotEmpty) const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onAddField,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add field'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Map<String, String> _buildValues() {
    final Map<String, String> result = <String, String>{};
    final Map<String, String> overrides =
        investigation.customProfile ?? <String, String>{};

    void setVal(String key, String value) {
      if (value.trim().isEmpty) return;
      result[key] = overrides[key] ?? value.trim();
    }

    setVal('Full Name', investigation.targetName);
    setVal('Username / Handle', investigation.username);
    setVal('Email Address', investigation.email);
    setVal('Occupation / Job Title', investigation.occupation);
    setVal('Company / Employer', investigation.company);
    setVal('Website / Blog', investigation.website);
    setVal('Domain(s)', investigation.domain);

    final String location = <String>[
      investigation.city,
      investigation.country
    ]
        .where((String v) => v.isNotEmpty)
        .join(', ');
    if (location.isNotEmpty) setVal('Physical Address', location);

    for (final Finding f in findings) {
      if (f.category == 'Reference details') {
        final String lower = f.label.toLowerCase();
        if (f.value.contains('after:') && f.value.contains('before:')) {
          continue;
        }
        if (lower.contains('born') || lower.contains('date of birth')) {
          final RegExp datePattern =
              RegExp(r'([A-Z][a-z]+ \d{1,2},? \d{4})');
          final Match? dateMatch = datePattern.firstMatch(f.value);
          if (dateMatch != null) {
            setVal('Date of Birth', dateMatch.group(1)!);
          } else {
            setVal('Date of Birth', f.value);
          }
          final int dateEnd = dateMatch != null
              ? dateMatch.end
              : f.value.indexOf(', ');
          if (dateEnd > 0 && dateEnd < f.value.length - 1) {
            String after = f.value.substring(dateEnd + 1).trim();
            after = after.replaceAll(RegExp(r'\(?age[d]?\s+\d+\)?\s*', caseSensitive: false), '');
            after = after.replaceAll(RegExp(r'^[,\s]+|[,\s]+$'), '');
            if (after.isNotEmpty) {
              setVal('Physical Address', after);
            }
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
        } else if (lower.contains('parent') ||
            lower.contains('sibling') ||
            lower.contains('brother') || lower.contains('sister')) {
          setVal('Relationships / Associates', f.value);
        } else if (lower.contains('height') || lower.contains('cm')) {
          setVal('Notes', f.value);
        } else if (lower.contains('weight') || lower.contains('kg')) {
          setVal('Notes', f.value);
        } else if (lower.contains('sport') || lower.contains('position played') ||
            lower.contains('member of') || lower.contains('team')) {
          setVal('Notes', f.value);
        } else if (lower.contains('award') || lower.contains('honour') ||
            lower.contains('prize')) {
          setVal('Notes', f.value);
        } else if (lower.contains('nickname') || lower.contains('alias') ||
            lower.contains('pseudonym') || lower.contains('also known')) {
          setVal('Notes', f.value);
        } else if (lower.contains('twitter') || lower.contains('instagram') ||
            lower.contains('facebook') || lower.contains('youtube') ||
            lower.contains('social media') || lower.contains('imdb')) {
          setVal('Social Media Profiles', f.value);
        } else if (lower.contains('net worth') || lower.contains('networth')) {
          setVal('Notes', f.value);
        } else if (lower.contains('notable work') || lower.contains('works')) {
          setVal('Notes', f.value);
        }
      }
    }

    for (final Finding f in findings) {
      if (f.category == 'Profile' && f.label == 'Photo URL') {
        result['_photo_url'] = f.value.trim();
  }
  if (f.category == 'Reference details' && f.label == 'Image') {
    result['_photo_url'] = f.value.trim();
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
      if (!_fieldKeys.contains(key) && key != '_photo' && overrides[key]!.trim().isNotEmpty) {
        result[key] = overrides[key]!.trim();
      }
    }

    return result;
  }

  String? _resolvePhotoUrl(Map<String, String> values) {
    final Map<String, String> overrides =
        investigation.customProfile ?? <String, String>{};
    String? url = overrides['_photo_url'];
    if (url == null || url.isEmpty) url = values['_photo_url'];
    if (url == null || url.isEmpty) {
      for (final Finding f in findings) {
        if ((f.category == 'Profile' && f.label == 'Photo URL') ||
            (f.category == 'Reference details' && f.label == 'Image')) {
          final String v = f.value.trim();
          if (v.isNotEmpty) { url = v; break; }
        }
      }
    }
    if (url != null && url.startsWith('/')) {
      url = 'https://duckduckgo.com$url';
    }
    return url;
  }
}
