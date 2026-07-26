import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../models/enums.dart';
import '../../models/finding.dart';
import '../../models/investigation.dart';
import '../../models/source_progress.dart';
import 'firestore_service.dart';
import 'osint_search_service.dart';

class InvestigationProvider extends ChangeNotifier {
  InvestigationProvider(this._firestore, this._searchService);

  final FirestoreService _firestore;
  final OsintSearchService _searchService;

  Timer? _debounceTimer;
  bool _debouncePending = false;

  final List<Investigation> _investigations = <Investigation>[];
  final Map<String, List<Finding>> _findings = <String, List<Finding>>{};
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
      _investigations
        ..clear()
        ..addAll(await _firestore.loadInvestigations(ownerId));
      for (final Investigation investigation in _investigations) {
        _findings[investigation.id] =
            await _firestore.loadFindings(investigation.id);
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
    try {
      await _firestore.saveInvestigation(investigation);
    } catch (_) {}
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
  }

  Future<void> deleteInvestigation(String investigationId) async {
    try {
      await _firestore.deleteInvestigation(investigationId);
    } catch (error) {
      throw Exception('Failed to delete: $error');
    }
    _investigations.removeWhere((Investigation item) => item.id == investigationId);
    _findings.remove(investigationId);
    _progress.remove(investigationId);
    notifyListeners();
  }

  Future<void> runSearch(String investigationId) async {
    final Investigation? investigation = byId(investigationId);
    if (investigation == null) return;
    _progress[investigationId] = _searchService.initialProgress(investigation);
    notifyListeners();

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
      _progress.remove(investigationId);
      _flushNotify();
      return;
    }

    _findings[investigationId] = <Finding>[];
    await _firestore.clearFindings(investigationId);
    final List<Finding> existing = _findings[investigationId]!;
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
    await updateInvestigation(inv.copyWith(
      status: InvestigationStatus.active,
      updatedAt: DateTime.now(),
      customProfile: profile,
    ));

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
  }

  void reset() {
    _investigations.clear();
    _findings.clear();
    _progress.clear();
    _initialized = false;
    _loading = false;
    _error = null;
    notifyListeners();
  }

}
