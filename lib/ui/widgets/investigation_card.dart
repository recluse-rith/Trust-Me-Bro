import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/enums.dart';
import '../../models/investigation.dart';
import 'status_chip.dart';

class InvestigationCard extends StatelessWidget {
  const InvestigationCard({
    required this.investigation,
    required this.findingCount,
    required this.onOpen,
    required this.onStatus,
    required this.onDelete,
    super.key,
  });

  final Investigation investigation;
  final int findingCount;
  final VoidCallback onOpen;
  final ValueChanged<InvestigationStatus> onStatus;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  CircleAvatar(
                    child: const Icon(Icons.person_search),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          investigation.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        Text(
                          investigation.targetName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (String value) {
                      if (value == 'delete') {
                        onDelete();
                      } else {
                        onStatus(InvestigationStatus.values.firstWhere(
                          (InvestigationStatus status) => status.name == value,
                        ));
                      }
                    },
                    itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                      if (investigation.status != InvestigationStatus.active)
                        const PopupMenuItem<String>(value: 'active', child: Text('Mark active')),
                      if (investigation.status != InvestigationStatus.completed)
                        const PopupMenuItem<String>(value: 'completed', child: Text('Mark completed')),
                      const PopupMenuDivider(),
                      const PopupMenuItem<String>(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  StatusChip(status: investigation.status),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.fact_check_outlined, size: 16),
                    label: Text('$findingCount findings'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Updated ${DateFormat.yMMMd().add_jm().format(investigation.updatedAt)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
