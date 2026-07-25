import 'dart:async';

import 'package:flutter/foundation.dart';

import '../app_config.dart';
import '../../models/enums.dart';
import '../../models/finding.dart';
import '../../models/history_event.dart';
import '../../models/investigation.dart';
import '../../models/source_progress.dart';
import 'firestore_service.dart';
import 'osint_search_service.dart';
import 'id_utils.dart';

class InvestigationProvider extends ChangeNotifier {
  InvestigationProvider(this._firestore, this._searchService);

  final FirestoreService _firestore;
  final OsintSearchService _searchService;

  Timer? _debounceTimer;
  bool _debouncePending = false;

  final List<Investigation> _investigations = <Investigation>[];
  final Map<String, List<Finding>> _findings = <String, List<Finding>>{};
  final Map<String, List<HistoryEvent>> _history = <String, List<HistoryEvent>>{};
  final Map<String, List<SourceProgress>> _progress =
      <String, List<SourceProgress>>{};

  void _debounceNotify() {
    _debouncePending = true;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 200), () {
      _debouncePending = false;
      notifyListeners();
    });
  }

  void _flushNotify() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    if (_debouncePending) {
      _debouncePending = false;
      notifyListeners();
    }
  }

  bool _loading = false;
  bool _initialized = false;
  String? _error;

  List<Investigation> get investigations => List.unmodifiable(_investigations);
  bool get loading => _loading;
  String? get error => _error;

  List<Finding> findingsFor(String investigationId) {
    final List<Finding> all = _findings[investigationId] ?? <Finding>[];
    return List.unmodifiable(all.where((Finding f) =>
        !(f.value.contains('after:') && f.value.contains('before:'))));
  }

  List<HistoryEvent> historyFor(String investigationId) =>
      List.unmodifiable(_history[investigationId] ?? <HistoryEvent>[]);

  List<SourceProgress> progressFor(String investigationId) =>
      List.unmodifiable(_progress[investigationId] ?? <SourceProgress>[]);

  Investigation? byId(String id) {
    for (final Investigation item in _investigations) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> initialize(String ownerId, {bool force = false}) async {
    if (_initialized && !force) return;
    _initialized = true;
    _loading = true;
    notifyListeners();
    try {
      if (AppConfig.useDemoData || !AppConfig.firebaseConfigured) {
        _loadDemo(ownerId);
      } else {
        _investigations
          ..clear()
          ..addAll(await _firestore.loadInvestigations(ownerId));
        for (final Investigation investigation in _investigations) {
          _findings[investigation.id] =
              await _firestore.loadFindings(investigation.id);
          _history[investigation.id] =
              await _firestore.loadHistory(investigation.id);
        }
      }
    } catch (error) {
      _error = error.toString().replaceFirst('Exception: ', '');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<Investigation> createInvestigation(Investigation investigation) async {
    _investigations.insert(0, investigation);
    _findings[investigation.id] = <Finding>[];
    _history[investigation.id] = <HistoryEvent>[];
    try {
      await _firestore.saveInvestigation(investigation);
    } catch (_) {}
    await addHistory(
      investigation.id,
      'Investigation created',
      'Created ${investigation.targetType.label.toLowerCase()} investigation for ${investigation.targetName}.',
    );
    notifyListeners();
    return investigation;
  }

  Future<void> updateInvestigation(Investigation updated) async {
    final int index = _investigations.indexWhere(
      (Investigation item) => item.id == updated.id,
    );
    if (index < 0) return;
    _investigations[index] = updated.copyWith(updatedAt: DateTime.now());
    notifyListeners();
    try {
      await _firestore.saveInvestigation(_investigations[index]);
    } catch (_) {}
  }

  Future<void> updateStatus(
    String investigationId,
    InvestigationStatus status,
  ) async {
    final Investigation? investigation = byId(investigationId);
    if (investigation == null) return;
    await updateInvestigation(investigation.copyWith(status: status));
    await addHistory(
      investigationId,
      'Status changed',
      'Status changed to ${status.label}.',
    );
  }

  Future<void> deleteInvestigation(String investigationId) async {
    try {
      await _firestore.deleteInvestigation(investigationId);
    } catch (error) {
      throw Exception('Failed to delete: $error');
    }
    _investigations.removeWhere((Investigation item) => item.id == investigationId);
    _findings.remove(investigationId);
    _history.remove(investigationId);
    _progress.remove(investigationId);
    notifyListeners();
  }

  Future<void> runSearch(String investigationId) async {
    final Investigation? investigation = byId(investigationId);
    if (investigation == null) return;
    _progress[investigationId] = _searchService.initialProgress(investigation);
    notifyListeners();
    await addHistory(investigationId, 'Search started',
        'Started ${_progress[investigationId]!.length} public-source checks.');

    List<Finding> returned = <Finding>[];
    try {
      returned = await _searchService.search(
        investigation,
        onProgress: (SourceProgress update) {
          final List<SourceProgress> current =
              _progress[investigationId] ?? <SourceProgress>[];
          final int index = current.indexWhere(
            (SourceProgress item) => item.sourceId == update.sourceId,
          );
          if (index >= 0) {
            current[index] = update;
          } else {
            current.add(update);
          }
          _progress[investigationId] = List<SourceProgress>.from(current);
          _debounceNotify();
        },
      );
    } catch (error) {
      _flushNotify();
      await addHistory(investigationId, 'Search failed',
          error.toString().replaceFirst('Exception: ', ''));
      _progress.remove(investigationId);
      _flushNotify();
      return;
    }

    final List<Finding> existing = _findings[investigationId] ?? <Finding>[];
    final Set<String> keys = existing
        .map((Finding finding) =>
            '${finding.sourceName}|${finding.label}|${finding.value}'.toLowerCase())
        .toSet();
    final List<Finding> fresh = returned.where((Finding finding) {
      final String key =
          '${finding.sourceName}|${finding.label}|${finding.value}'.toLowerCase();
      return keys.add(key);
    }).toList();
    existing.addAll(fresh);
    _findings[investigationId] = existing;
    for (final Finding finding in fresh) {
      try {
        await _firestore.saveFinding(finding);
      } catch (_) {}
    }
    String? photoUrl;
    for (final Finding f in fresh) {
      if ((f.category == 'Profile' && f.label == 'Photo URL') ||
          (f.category == 'Reference details' && f.label == 'Image')) {
        photoUrl = f.value.trim();
        break;
      }
    }
    final Investigation inv = _investigations.firstWhere((Investigation i) => i.id == investigationId);
    final Map<String, String> profile = Map<String, String>.from(inv.customProfile ?? <String, String>{});
    if (photoUrl != null && photoUrl.isNotEmpty) profile['_photo_url'] = photoUrl;
    int autoAccepted = 0;
    int crossConfirmed = 0;
    for (final Finding f in fresh) {
      if (f.reviewStatus == FindingReviewStatus.accepted && f.confidence == ConfidenceLevel.confirmed) {
        autoAccepted++;
        if (f.note.contains('Confirmed by')) crossConfirmed++;
      }
    }

    await updateInvestigation(inv.copyWith(
      status: InvestigationStatus.active,
      updatedAt: DateTime.now(),
      customProfile: profile,
    ));

    final String summary;
    if (crossConfirmed > 0) {
      summary = 'Added ${fresh.length} findings ($crossConfirmed cross-verified, $autoAccepted auto-accepted).';
    } else if (autoAccepted > 0) {
      summary = 'Added ${fresh.length} findings ($autoAccepted auto-accepted).';
    } else {
      summary = 'Added ${fresh.length} new findings. Review each possible match manually.';
    }
    await addHistory(
      investigationId,
      'Search completed',
      summary,
    );
    _progress.remove(investigationId);
    _flushNotify();
  }

  Future<void> addFinding(Finding finding) async {
    final List<Finding> list = _findings.putIfAbsent(
      finding.investigationId,
      () => <Finding>[],
    );
    final int index = list.indexWhere((Finding item) => item.id == finding.id);
    if (index >= 0) {
      list[index] = finding;
    } else {
      list.insert(0, finding);
    }
    notifyListeners();
    try {
      await _firestore.saveFinding(finding);
    } catch (_) {}
  }

  Future<void> reviewFinding(
    Finding finding, {
    required FindingReviewStatus reviewStatus,
    required ConfidenceLevel confidence,
    required String note,
  }) async {
    final Finding updated = finding.copyWith(
      reviewStatus: reviewStatus,
      confidence: confidence,
      note: note,
    );
    await addFinding(updated);
    await addHistory(
      finding.investigationId,
      reviewStatus == FindingReviewStatus.accepted
          ? 'Finding accepted'
          : 'Finding rejected',
      '${finding.label}: ${finding.value}',
    );
  }

  Future<void> addHistory(
    String investigationId,
    String action,
    String description,
  ) async {
    final HistoryEvent event = HistoryEvent(
      id: IdUtils.create('history'),
      action: action,
      description: description,
      createdAt: DateTime.now(),
    );
    _history.putIfAbsent(investigationId, () => <HistoryEvent>[]).insert(0, event);
    notifyListeners();
    try {
      await _firestore.saveHistory(investigationId, event);
    } catch (_) {}
  }

  void reset() {
    _investigations.clear();
    _findings.clear();
    _history.clear();
    _progress.clear();
    _initialized = false;
    _loading = false;
    _error = null;
    notifyListeners();
  }

  void _loadDemo(String ownerId) {
    final DateTime now = DateTime.now();
    final Investigation person = Investigation(
      id: 'demo_person',
      ownerId: ownerId,
      title: 'Lecturer public profile review',
      targetType: InvestigationType.person,
      targetName: 'Sample Lecturer',
      username: 'samplelecturer',
      email: '',
      company: 'Example University',
      country: 'Cambodia',
      city: 'Phnom Penh',
      domain: '',
      website: '',
      occupation: 'Lecturer',
      industry: '',
      description: 'Demo investigation showing the review workflow.',
      status: InvestigationStatus.active,
      selectedSources: const <String>['github', 'wikidata', 'wikipedia', 'openalex'],
      createdAt: now.subtract(const Duration(days: 2)),
      updatedAt: now.subtract(const Duration(hours: 3)),
    );
    _investigations
      ..clear()
      ..add(person);
    _findings[person.id] = <Finding>[
      Finding(
        id: 'demo_finding_1',
        investigationId: person.id,
        category: 'Online presence',
        label: 'Possible GitHub profile',
        value: '@samplelecturer',
        sourceName: 'GitHub',
        sourceUrl: 'https://github.com/',
        confidence: ConfidenceLevel.unconfirmed,
        reviewStatus: FindingReviewStatus.pending,
        note: 'Demo Data — identity not confirmed.',
        collectedAt: now.subtract(const Duration(hours: 3)),
      ),
      Finding(
        id: 'demo_finding_2',
        investigationId: person.id,
        category: 'Academic profile',
        label: 'Possible institution',
        value: 'Example University',
        sourceName: 'OpenAlex',
        sourceUrl: 'https://openalex.org/',
        confidence: ConfidenceLevel.confirmed,
        reviewStatus: FindingReviewStatus.accepted,
        note: 'Demo Data — accepted for presentation.',
        collectedAt: now.subtract(const Duration(hours: 3)),
      ),
    ];
    _history[person.id] = <HistoryEvent>[
      HistoryEvent(
        id: 'demo_history_1',
        action: 'Search completed',
        description: 'Added 2 demo findings.',
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      HistoryEvent(
        id: 'demo_history_2',
        action: 'Investigation created',
        description: 'Demo investigation created.',
        createdAt: now.subtract(const Duration(days: 2)),
      ),
    ];
  }
}
