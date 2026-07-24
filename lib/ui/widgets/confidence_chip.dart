import 'package:flutter/material.dart';

import '../../models/enums.dart';

class ConfidenceChip extends StatelessWidget {
  const ConfidenceChip({required this.confidence, this.textColor, super.key});

  final ConfidenceLevel confidence;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    return Chip(
      visualDensity: VisualDensity.compact,
      label: Text(confidence.label, style: textColor != null ? TextStyle(color: textColor) : null),
      avatar: Icon(Icons.verified_outlined, size: 16, color: textColor),
    );
  }
}
