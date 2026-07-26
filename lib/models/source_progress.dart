import 'enums.dart';

class SourceProgress {
  const SourceProgress({
    required this.sourceId,
    required this.displayName,
    required this.state,
    this.message = '',
  });

  final String sourceId;
  final String displayName;
  final SourceState state;
  final String message;

  SourceProgress copyWith({SourceState? state, String? message}) {
    return SourceProgress(
      sourceId: sourceId,
      displayName: displayName,
      state: state ?? this.state,
      message: message ?? this.message,
    );
  }
}
