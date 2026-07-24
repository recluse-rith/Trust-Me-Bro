enum InvestigationType { person }

enum InvestigationStatus { active, completed }

enum FindingReviewStatus { pending, accepted, rejected }

enum ConfidenceLevel { unconfirmed, confirmed }

enum SourceState { waiting, searching, completed, empty, failed }

extension EnumLabel on Enum {
  String get label {
    final String raw = name;
    return raw
        .replaceAllMapped(RegExp(r'([A-Z])'), (Match m) => ' ${m.group(1)}')
        .trim()
        .split(' ')
        .map((String word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }
}
