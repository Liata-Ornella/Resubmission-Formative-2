import 'package:flutter/material.dart';

import '../core/formatting.dart';
import '../models/incident.dart';
import '../screens/shared/incident_details_screen.dart';
import 'status_widgets.dart';

/// Summary of one incident in a list. Tapping opens the live details screen.
class IncidentCard extends StatelessWidget {
  final Incident incident;
  final bool isStaff;

  const IncidentCard({
    super.key,
    required this.incident,
    required this.isStaff,
  });

  @override
  Widget build(BuildContext context) {
    final subtitleStyle = TextStyle(color: Colors.grey.shade700, fontSize: 13);

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => IncidentDetailsScreen(
              incidentId: incident.id,
              isStaff: isStaff,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: incident.status.color.withValues(alpha: 0.12),
                child: Icon(incident.status.icon, color: incident.status.color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      incident.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${incident.category} • ${incident.location}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: subtitleStyle,
                    ),
                    if (isStaff)
                      Text(
                        'Reporter: ${incident.displayReporter}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: subtitleStyle,
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusChip(status: incident.status),
                        if (isStaff ||
                            incident.priority.index >=
                                IncidentPriority.high.index)
                          PriorityChip(priority: incident.priority),
                        if (incident.hasPhoto)
                          Icon(
                            Icons.photo_outlined,
                            size: 18,
                            color: Colors.grey.shade600,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '#${incident.reference} • ${relativeTime(incident.createdAt)}',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
