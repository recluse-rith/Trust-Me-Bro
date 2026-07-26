import 'package:flutter/material.dart';

import '../../models/enums.dart';
import '../../models/source_progress.dart';

class SourceProgressCard extends StatelessWidget {
  const SourceProgressCard({required this.progress, super.key});

  final SourceProgress progress;

  @override
  Widget build(BuildContext context) {
    final Widget icon = switch (progress.state) {
      SourceState.waiting => const Icon(Icons.schedule),
      SourceState.searching => const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      SourceState.completed => const Icon(Icons.check_circle, color: Colors.green),
      SourceState.empty => const Icon(Icons.inbox_outlined),
      SourceState.failed => const Icon(Icons.error_outline, color: Colors.orange),
    };
    return Card(
      child: ListTile(
        leading: icon,
        title: Text(progress.displayName),
        subtitle: progress.message.isEmpty ? null : Text(progress.message),
        trailing: Text(progress.state.label),
      ),
    );
  }
}
