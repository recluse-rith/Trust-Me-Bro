import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/enums.dart';
import '../../models/finding.dart';

class FindingCard extends StatelessWidget {
  const FindingCard({
    required this.finding,
    required this.onAccept,
    required this.onReject,
    this.onEdit,
    super.key,
  });

  final Finding finding;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color chipTextColor = isDark ? Colors.white : Colors.black;
    final Color? cardColor;
    switch (finding.reviewStatus) {
      case FindingReviewStatus.accepted:
        cardColor = const Color(0xFFE8F5E9);
        break;
      case FindingReviewStatus.pending:
        cardColor = const Color(0xFFFFF9C4);
        break;
      case FindingReviewStatus.rejected:
        cardColor = null;
        break;
    }
    return Card(color: cardColor,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(finding.category,
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Colors.black)),
                      const SizedBox(height: 4),
                      Text(
                        finding.label,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: Colors.black,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ),
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(finding.reviewStatus.label,
                      style: TextStyle(color: chipTextColor)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SelectableText(finding.value, style: TextStyle(color: Colors.black)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                Chip(
                  visualDensity: VisualDensity.compact,
                  avatar: Icon(Icons.public, size: 16, color: chipTextColor),
                  label: Text(finding.sourceName,
                      style: TextStyle(color: chipTextColor)),
                ),
              ],
            ),
            if (finding.note.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Text(finding.note, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black)),
            ],
            const SizedBox(height: 10),
            Text(
              DateFormat.yMMMd().add_jm().format(finding.collectedAt),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: onAccept,
                  icon: const Icon(Icons.check),
                  label: const Text('Accept', style: TextStyle(color: Colors.black)),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.black),
                ),
                OutlinedButton.icon(
                  onPressed: onReject,
                  icon: const Icon(Icons.close),
                  label: const Text('Reject', style: TextStyle(color: Colors.black)),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.black),
                ),
                if (finding.sourceUrl.isNotEmpty)
                  TextButton.icon(
                    onPressed: () async {
                      final Uri? uri = Uri.tryParse(finding.sourceUrl);
                      if (uri != null) {
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                      }
                    },
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Source', style: TextStyle(color: Colors.black)),
                    style: TextButton.styleFrom(foregroundColor: Colors.black),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
