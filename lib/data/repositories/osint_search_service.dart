import '../../models/enums.dart';
import '../../models/finding.dart';
import '../../models/investigation.dart';
import '../../models/source_progress.dart';
import 'crossref_service.dart';
import 'duckduckgo_service.dart';
import 'emailrep_service.dart';
import 'github_service.dart';
import 'google_kg_service.dart';
import 'openalex_service.dart';
import 'orcid_service.dart';
import 'osint_source_service.dart';
import 'social_profile_service.dart';
import 'wikidata_service.dart';
import 'wikipedia_service.dart';
import 'xposed_or_not_service.dart';

class OsintSearchService {
  OsintSearchService()
      : _services = <OsintSourceService>[
          GitHubService(),
          WikidataService(),
          WikipediaService(),
          OpenAlexService(),
          XposedOrNotService(),
          EmailRepService(),
          DuckDuckGoService(),
          OrcidService(),
          CrossrefService(),
          SocialProfileService(),
          GoogleKgService(),
        ];

  final List<OsintSourceService> _services;

  List<SourceProgress> initialProgress(Investigation investigation) {
    return _selected(investigation)
        .map((OsintSourceService service) => SourceProgress(
              sourceId: service.id,
              displayName: service.displayName,
              state: SourceState.waiting,
            ))
        .toList();
  }

  Future<List<Finding>> search(
    Investigation investigation, {
    required void Function(SourceProgress progress) onProgress,
  }) async {
    final _PassResult first = await _runSources(
      investigation,
      _selected(investigation),
      onProgress,
    );

    final String? corrected = _wikipediaCorrection(
      investigation.targetName,
      first.findings,
    );

    if (corrected != null) {
      final List<OsintSourceService> toRetry = _servicesToRetry(
        first,
        investigation,
      );
      if (toRetry.isNotEmpty) {
        final Investigation retryInvestigation = investigation.copyWith(
          targetName: corrected,
        );
        for (final OsintSourceService service in toRetry) {
          onProgress(SourceProgress(
            sourceId: service.id,
            displayName: service.displayName,
            state: SourceState.searching,
            message: 'Re-trying with "$corrected"',
          ));
        }
        final _PassResult second = await _runSources(
          retryInvestigation,
          toRetry,
          onProgress,
        );
        first.findings.addAll(second.findings);
      }
    }

    List<Finding> findings = _deduplicate(first.findings);
    findings = _crossReference(findings, investigation.targetName);
    return findings;
  }

  List<OsintSourceService> _selected(Investigation investigation) {
    return _services
        .where((OsintSourceService service) =>
            investigation.selectedSources.contains(service.id) &&
            service.supports(investigation))
        .toList();
  }

  Future<_PassResult> _runSources(
    Investigation investigation,
    List<OsintSourceService> sources,
    void Function(SourceProgress progress) onProgress,
  ) async {
    final List<Finding> findings = <Finding>[];
    final Set<String> emptyOrFailed = <String>{};

    await Future.wait(sources.map((OsintSourceService service) async {
      onProgress(SourceProgress(
        sourceId: service.id,
        displayName: service.displayName,
        state: SourceState.searching,
      ));
      try {
        final List<Finding> result = await service
            .search(investigation)
            .timeout(const Duration(seconds: 15));
        findings.addAll(result);
        if (result.isEmpty) {
          emptyOrFailed.add(service.id);
          onProgress(SourceProgress(
            sourceId: service.id,
            displayName: service.displayName,
            state: SourceState.empty,
            message: 'No results found.',
          ));
        } else {
          onProgress(SourceProgress(
            sourceId: service.id,
            displayName: service.displayName,
            state: SourceState.completed,
            message: '${result.length} findings',
          ));
        }
      } catch (error) {
        emptyOrFailed.add(service.id);
        onProgress(SourceProgress(
          sourceId: service.id,
          displayName: service.displayName,
          state: SourceState.failed,
          message: _friendly(error),
        ));
      }
    }));

    return _PassResult(findings: findings, emptyOrFailed: emptyOrFailed);
  }

  List<Finding> _crossReference(List<Finding> findings, String targetName) {
    if (findings.isEmpty) return findings;

    final Map<String, int> agreementCounts = <String, int>{};
    final Map<String, List<String>> agreementSources = <String, List<String>>{};

    for (final Finding f in findings) {
      if (f.category == 'Possible profile' || f.category == 'Social Media Profiles') continue;
      if (f.label == 'Matched entity' || f.label == 'Possible Wikipedia article' ||
          f.label == 'Detailed description' || f.label == 'Knowledge Graph ID' ||
          f.label == 'Image source' || f.label == 'Photo URL' || f.label == 'Image') {
        continue;
      }
      final String key = _normalize('${f.label}|${f.value}');
      agreementCounts[key] = (agreementCounts[key] ?? 0) + 1;
      agreementSources.putIfAbsent(key, () => <String>[]).add(f.sourceName);
    }

    final List<Finding> verified = <Finding>[];
    final Set<String> seen = <String>{};

    for (final Finding f in findings) {
      if (f.category == 'Possible profile' || f.category == 'Social Media Profiles' ||
          f.label == 'Matched entity' || f.label == 'Possible Wikipedia article' ||
          f.label == 'Detailed description' || f.label == 'Knowledge Graph ID' ||
          f.label == 'Image source') {
        verified.add(f);
        seen.add(f.id);
        continue;
      }

      final String key = _normalize('${f.label}|${f.value}');
      if (seen.contains(key)) continue;
      seen.add(key);

      final int agreements = agreementCounts[key] ?? 1;
      final List<String> sources = agreementSources[key] ?? <String>[f.sourceName];

      String note;
      if (agreements >= 3) {
        note = 'Strong consensus ($agreements sources).';
      } else if (agreements >= 2) {
        note = 'Confirmed by $agreements sources: ${sources.join(", ")}';
      } else {
        note = 'Single source (${f.sourceName}). Verify manually.';
      }

      verified.add(f.copyWith(
        confidence: agreements >= 2 ? ConfidenceLevel.confirmed : f.confidence,
        reviewStatus: agreements >= 2 ? FindingReviewStatus.accepted : f.reviewStatus,
        note: note,
      ));
    }

    return verified;
  }

  static String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String? _wikipediaCorrection(String originalName, List<Finding> findings) {
    for (final Finding finding in findings) {
      if (finding.sourceName != 'Wikipedia') continue;
      final int sep = finding.value.indexOf(' — ');
      if (sep < 0) continue;
      final String title = finding.value.substring(0, sep).trim();
      if (title.isNotEmpty &&
          title.toLowerCase() != originalName.toLowerCase()) {
        return title;
      }
    }
    return null;
  }

  List<OsintSourceService> _servicesToRetry(
    _PassResult pass,
    Investigation investigation,
  ) {
    return _selected(investigation)
        .where((OsintSourceService service) =>
            pass.emptyOrFailed.contains(service.id))
        .toList();
  }

  List<Finding> _deduplicate(List<Finding> findings) {
    final Set<String> seen = <String>{};
    return findings.where((Finding finding) {
      final String key =
          '${finding.sourceName}|${finding.label}|${finding.value}'.toLowerCase();
      return seen.add(key);
    }).toList();
  }

  String _friendly(Object error) {
    final String text = error.toString().replaceFirst('Exception: ', '');
    return text.length > 140 ? '${text.substring(0, 140)}…' : text;
  }
}

class _PassResult {
  const _PassResult({
    required this.findings,
    required this.emptyOrFailed,
  });

  final List<Finding> findings;
  final Set<String> emptyOrFailed;
}
