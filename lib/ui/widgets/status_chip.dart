import 'package:flutter/material.dart';

import '../../models/enums.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({required this.status, super.key});

  final InvestigationStatus status;

  @override
  Widget build(BuildContext context) {
    final Color color = switch (status) {
      InvestigationStatus.active => Colors.blue,
      InvestigationStatus.completed => Colors.green,
    };
    return Chip(
      visualDensity: VisualDensity.compact,
      avatar: Icon(Icons.circle, size: 10, color: color),
      label: Text(status.label),
    );
  }
}
