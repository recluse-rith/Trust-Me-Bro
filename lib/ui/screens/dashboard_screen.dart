import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/app_config.dart';
import '../../models/enums.dart';
import '../../models/investigation.dart';
import '../../data/repositories/auth_provider.dart';
import '../../data/repositories/investigation_provider.dart';
import '../../data/repositories/theme_provider.dart';
import '../../data/repositories/biometric_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/investigation_card.dart';
import 'investigation_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  InvestigationStatus? _filter;
  bool _biometricPassed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkBiometric());
  }

  Future<void> _checkBiometric() async {
    if (!mounted || _biometricPassed) return;
    final BiometricService bio = BiometricService();
    if (!await bio.isAvailable) {
      if (mounted) setState(() => _biometricPassed = true);
      return;
    }
    if (!await bio.authenticate(reason: 'Unlock TrustMeBro')) return;
    if (mounted) setState(() => _biometricPassed = true);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    await context.read<AuthProvider>().signOut();
    if (mounted) context.read<InvestigationProvider>().reset();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  void _openProfileSheet() {
    final AuthProvider auth = context.read<AuthProvider>();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  child: Text(_initial(auth.user?.displayName)),
                ),
                title: Text(auth.user?.displayName ?? 'User'),
                subtitle: Text(auth.user?.email ?? ''),
              ),
              if (AppConfig.useDemoData)
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.science_outlined),
                  title: Text('Demo Mode'),
                  subtitle: Text('Data is stored in memory for this session.'),
                ),
              const Divider(),
              const Text('Appearance'),
              Consumer<ThemeProvider>(
                builder: (BuildContext context, ThemeProvider theme, _) =>
                    DropdownButtonFormField<ThemeMode>(
                  initialValue: theme.themeMode,
                  items: const <DropdownMenuItem<ThemeMode>>[
                    DropdownMenuItem(value: ThemeMode.system, child: Text('System')),
                    DropdownMenuItem(value: ThemeMode.light, child: Text('Light')),
                    DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
                  ],
                  onChanged: (ThemeMode? value) {
                    if (value != null) theme.setThemeMode(value);
                  },
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () async {
                  await launchUrl(
                    Uri.parse('https://myaccount.google.com/connections'),
                    mode: LaunchMode.externalApplication,
                  );
                },
                icon: const Icon(Icons.manage_accounts_outlined),
                label: const Text('My Google Connections'),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Self-audit shortcut only. TrustMeBro does not read another person’s private Google connections.',
                  textAlign: TextAlign.center,
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _logout();
                },
                icon: const Icon(Icons.logout),
                label: const Text('Log out'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Investigation investigation) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Delete investigation?'),
        content: Text('This removes "${investigation.title}" and its findings.'),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      try {
        await context
            .read<InvestigationProvider>()
            .deleteInvestigation(investigation.id);
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$error')),
        );
      }
    }
  }

  String _initial(String? value) {
    final String text = value?.trim() ?? '';
    return text.isEmpty ? 'U' : text.substring(0, 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    if (!_biometricPassed) {
      if (context.watch<AuthProvider>().user == null) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      }
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.fingerprint, size: 64,
                  color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 16),
              Text('Unlock with biometrics',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _checkBiometric,
                icon: const Icon(Icons.lock_open),
                label: const Text('Unlock'),
              ),
            ],
          ),
        ),
      );
    }
    final String? uid = context.watch<AuthProvider>().user?.uid;
    if (uid != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<InvestigationProvider>().initialize(uid);
      });
    }
    final InvestigationProvider provider = context.watch<InvestigationProvider>();
    final String search = _searchController.text.trim().toLowerCase();
    final List<Investigation> filtered = provider.investigations.where((Investigation item) {
      final bool matchesFilter = _filter == null || item.status == _filter;
      final String haystack = <String>[
        item.title,
        item.targetName,
        item.email,
        item.username,
        item.company,
        item.domain,
      ].join(' ').toLowerCase();
      return matchesFilter && (search.isEmpty || haystack.contains(search));
    }).toList();
    final int active = provider.investigations
        .where((Investigation item) => item.status == InvestigationStatus.active)
        .length;
    final int completed = provider.investigations
        .where((Investigation item) => item.status == InvestigationStatus.completed)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.appName),
        actions: <Widget>[
          IconButton(
            onPressed: _openProfileSheet,
            tooltip: 'Profile and settings',
            icon: const Icon(Icons.account_circle_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: provider.investigations.isNotEmpty
          ? FloatingActionButton(
              onPressed: () => Navigator.pushNamed(context, '/investigation/create'),
              child: const Icon(Icons.add),
            )
          : null,

      body: provider.loading
          ? const Center(child: CircularProgressIndicator())
          : provider.error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(Icons.cloud_off, size: 64),
                        const SizedBox(height: 16),
                        const Text('Could not load investigations'),
                        const SizedBox(height: 8),
                        Text(provider.error!, textAlign: TextAlign.center),
                        const SizedBox(height: 20),
                        OutlinedButton.icon(
                          onPressed: () {
                            context.read<InvestigationProvider>().reset();
                            context
                                .read<InvestigationProvider>()
                                .initialize(
                                  context.read<AuthProvider>().user?.uid ?? '',
                                  force: true,
                                );
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
              onRefresh: () async {},
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: <Widget>[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate(<Widget>[
                        Text(
                          'Welcome, ${context.watch<AuthProvider>().user?.displayName ?? 'Investigator'}',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 6),
                        const SizedBox(height: 20),
                        LayoutBuilder(
                          builder: (BuildContext context, BoxConstraints constraints) {
                            final int columns = constraints.maxWidth > 760 ? 3 : 1;
                            final List<Widget> stats = <Widget>[
                              _StatCard(label: 'Total', value: provider.investigations.length, icon: Icons.folder_copy_outlined),
                              _StatCard(label: 'Active', value: active, icon: Icons.radar),
                              _StatCard(label: 'Completed', value: completed, icon: Icons.task_alt),
                            ];
                            if (columns == 1) {
                              return Column(
                                children: stats
                                    .map((Widget item) => Padding(
                                          padding: const EdgeInsets.only(bottom: 10),
                                          child: item,
                                        ))
                                    .toList(),
                              );
                            }
                            return Row(
                              children: stats
                                  .map((Widget item) => Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.only(right: 10),
                                          child: item,
                                        ),
                                      ))
                                  .toList(),
                            );
                          },
                        ),
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: 'Search investigations',
                                  prefixIcon: const Icon(Icons.search),
                                  suffixIcon: _searchController.text.isEmpty
                                      ? null
                                      : IconButton(
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() {});
                                          },
                                          icon: const Icon(Icons.clear),
                                        ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 150,
                              child: DropdownButtonFormField<InvestigationStatus?>(
                                initialValue: _filter,
                                decoration: const InputDecoration(labelText: 'Status'),
                                items: <DropdownMenuItem<InvestigationStatus?>>[
                                  const DropdownMenuItem(value: null, child: Text('All')),
                                  ...InvestigationStatus.values.map(
                                    (InvestigationStatus status) => DropdownMenuItem(
                                      value: status,
                                      child: Text(status.label),
                                    ),
                                  ),
                                ],
                                onChanged: (InvestigationStatus? value) => setState(() => _filter = value),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        if (filtered.isEmpty)
                          EmptyState(
                            icon: Icons.travel_explore,
                            title: provider.investigations.isEmpty
                                ? 'No investigations yet'
                                : 'Nothing matches',
                            message: provider.investigations.isEmpty
                                ? 'Create a person investigation to begin.'
                                : 'Try another search or status filter.',
                            actionLabel: provider.investigations.isEmpty ? 'Create investigation' : null,
                            onAction: provider.investigations.isEmpty
                                ? () => Navigator.pushNamed(context, '/investigation/create')
                                : null,
                          )
                        else
                          LayoutBuilder(
                            builder: (BuildContext context, BoxConstraints constraints) {
                              final int columns = constraints.maxWidth > 850 ? 2 : 1;
                              if (columns == 1) {
                                return Column(
                                  children: filtered
                                      .map((Investigation item) => Padding(
                                            padding: const EdgeInsets.only(bottom: 12),
                                            child: _card(provider, item),
                                          ))
                                      .toList(),
                                );
                              }
                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: filtered.length,
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent: 230,
                                ),
                                itemBuilder: (BuildContext context, int index) =>
                                    _card(provider, filtered[index]),
                              );
                            },
                          ),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _card(InvestigationProvider provider, Investigation item) {
    return InvestigationCard(
      investigation: item,
      findingCount: provider.findingsFor(item.id).length,
      onOpen: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => InvestigationDetailScreen(investigationId: item.id),
        ),
      ),
      onStatus: (InvestigationStatus status) => provider.updateStatus(item.id, status),
      onDelete: () => _confirmDelete(item),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon});

  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: <Widget>[
            CircleAvatar(child: Icon(icon)),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('$value', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                Text(label),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
