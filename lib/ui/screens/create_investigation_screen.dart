import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/enums.dart';
import '../../models/investigation.dart';
import '../../data/repositories/auth_provider.dart';
import '../../data/repositories/investigation_provider.dart';
import '../../data/repositories/id_utils.dart';
import '../../data/repositories/validators.dart';
import 'investigation_detail_screen.dart';

class CreateInvestigationScreen extends StatefulWidget {
  const CreateInvestigationScreen({super.key});

  @override
  State<CreateInvestigationScreen> createState() =>
      _CreateInvestigationScreenState();
}

class _CreateInvestigationScreenState
    extends State<CreateInvestigationScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _targetName = TextEditingController();
  final TextEditingController _username = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _country = TextEditingController();
  final TextEditingController _city = TextEditingController();
  final TextEditingController _description = TextEditingController();

  final Set<String> _selectedSources = <String>{
    'github',
    'wikidata',
    'wikipedia',
    'openalex',
    'xposedornot',
    'emailrep',
    'duckduckgo',
    'orcid',
    'crossref',
    'social',
    'googlekg',
  };
  bool _saving = false;

  static const Map<String, ({String label, String description})> _sourceInfo =
      <String, ({String label, String description})>{
    'github': (
      label: 'GitHub',
      description: 'Possible public developer profiles and organizations.'
    ),
    'wikidata': (
      label: 'Wikidata',
      description: 'Structured public entity candidates.'
    ),
    'wikipedia': (
      label: 'Wikipedia',
      description: 'Public reference articles requiring manual review.'
    ),
    'openalex': (
      label: 'OpenAlex',
      description: 'Academic authors, works, and institutions.'
    ),
    'xposedornot': (
      label: 'XposedOrNot Breach Check',
      description: 'Checks email against known data breaches (free).'
    ),
    'emailrep': (
      label: 'EmailRep.io',
      description: 'Email reputation, linked profiles, and breach references.'
    ),
    'duckduckgo': (
      label: 'DuckDuckGo Reference',
      description: 'Structured infobox and summary from multiple sources.'
    ),
    'orcid': (
      label: 'ORCID Researcher',
      description: 'Academic researcher profiles, keywords, and external IDs.'
    ),
    'crossref': (
      label: 'Crossref Publications',
      description: 'Academic publications and scholarly works.'
    ),
    'googlekg': (
      label: 'Google Knowledge Graph',
      description: 'Structured entity data, descriptions, images, and links from Google.'
    ),
    'social': (
      label: 'Social Profiles',
      description: 'Generates likely profile URLs from username or name.'
    ),
  };

  @override
  void dispose() {
    for (final TextEditingController controller in <TextEditingController>[
      _title,
      _targetName,
      _username,
      _email,
      _country,
      _city,
      _description,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  List<String> get _availableSources {
    final List<String> core = <String>[
      'github',
      'wikidata',
      'wikipedia',
      'openalex',
      'duckduckgo',
      'orcid',
      'crossref',
    ];
    if (_email.text.trim().isNotEmpty) {
      core.addAll(<String>['xposedornot', 'emailrep']);
    }
    if (_username.text.trim().isNotEmpty || _targetName.text.trim().isNotEmpty) {
      core.add('social');
    }
    return core;
  }

  Future<void> _save({required bool searchNow}) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final DateTime now = DateTime.now();
    final String ownerId = context.read<AuthProvider>().user?.uid ?? 'demo-user';
    final Investigation investigation = Investigation(
      id: IdUtils.create('investigation'),
      ownerId: ownerId,
      title: _title.text.trim(),
      targetType: InvestigationType.person,
      targetName: _targetName.text.trim(),
      username: _username.text.trim(),
      email: _email.text.trim().toLowerCase(),
      company: '',
      country: _country.text.trim(),
      city: _city.text.trim(),
      domain: '',
      website: '',
      occupation: '',
      industry: '',
      description: _description.text.trim(),
      status: InvestigationStatus.active,
      selectedSources: _selectedSources.toList(),
      createdAt: now,
      updatedAt: now,
    );
    final InvestigationProvider provider =
        context.read<InvestigationProvider>();
    await provider.createInvestigation(investigation);
    if (!mounted) return;
    setState(() => _saving = false);
    if (!searchNow) {
      Navigator.pop(context);
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(
          builder: (_) =>
              InvestigationDetailScreen(investigationId: investigation.id),
        ),
      );
    });
    unawaited(provider.runSearch(investigation.id));
  }

  @override
  Widget build(BuildContext context) {
    final List<String> sources = _availableSources;
    _selectedSources.removeWhere((String item) => !sources.contains(item));
    return Scaffold(
      appBar: AppBar(title: const Text('Create investigation')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
            children: <Widget>[
              const _SectionTitle(
                title: 'Basic information',
                subtitle: 'Only the title and target name are required.',
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _title,
                validator: (String? value) =>
                    Validators.requiredText(value, field: 'Investigation title'),
                decoration: const InputDecoration(
                  labelText: 'Investigation title',
                  prefixIcon: Icon(Icons.folder_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _targetName,
                validator: (String? value) =>
                    Validators.requiredText(value, field: 'Target name'),
                decoration: const InputDecoration(
                  labelText: 'Full name',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
              ),
              const SizedBox(height: 20),
              const _SectionTitle(
                title: 'Extra details',
                subtitle: 'Username and email are used in source lookups. The rest is for your records.',
              ),
              TextFormField(
                controller: _username,
                decoration: const InputDecoration(
                  labelText: 'Known username',
                  prefixIcon: Icon(Icons.alternate_email),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                validator: (String? value) => value == null || value.trim().isEmpty
                    ? null
                    : Validators.email(value),
                decoration: const InputDecoration(
                  labelText: 'Email (optional)',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextFormField(
                      controller: _country,
                      decoration: const InputDecoration(labelText: 'Country'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _city,
                      decoration: const InputDecoration(labelText: 'City'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Description or purpose',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 22),
              const _SectionTitle(
                title: 'Free public sources',
                subtitle: 'Independent sources run together. One failure will not stop the others.',
              ),
              ...sources.map((String id) {
                final ({String label, String description}) info = _sourceInfo[id]!;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: CheckboxListTile(
                    value: _selectedSources.contains(id),
                    onChanged: (bool? selected) => setState(() {
                      if (selected ?? false) {
                        _selectedSources.add(id);
                      } else {
                        _selectedSources.remove(id);
                      }
                    }),
                    title: Text(info.label),
                    subtitle: Text(info.description),
                    secondary: const Icon(Icons.public),
                  ),
                );
              }),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Icon(Icons.gpp_good_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Use only your own data, public information, or investigations for which you have permission. A possible match is not automatically the correct person or company.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: _saving || _selectedSources.isEmpty
                      ? null
                      : () => _save(searchNow: true),
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search),
                  label: const Text('Create & search'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 4),
          Text(subtitle),
        ],
      ),
    );
  }
}
