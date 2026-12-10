import 'package:flutter/material.dart';

import '../models/incident.dart';

/// Colours and icons for each status and priority. Kept out of the model so
/// the model has no UI dependencies.
extension IncidentStatusStyle on IncidentStatus {
  Color get color {
    switch (this) {
      case IncidentStatus.submitted:
        return Colors.orange.shade800;
      case IncidentStatus.underReview:
        return Colors.purple.shade600;
      case IncidentStatus.inProgress:
        return Colors.indigo.shade600;
      case IncidentStatus.resolved:
        return Colors.green.shade700;
    }
  }

  IconData get icon {
    switch (this) {
      case IncidentStatus.submitted:
        return Icons.inbox_outlined;
      case IncidentStatus.underReview:
        return Icons.visibility_outlined;
      case IncidentStatus.inProgress:
        return Icons.build_circle_outlined;
      case IncidentStatus.resolved:
        return Icons.check_circle_outline;
    }
  }
}

extension IncidentPriorityStyle on IncidentPriority {
  Color get color {
    switch (this) {
      case IncidentPriority.low:
        return Colors.blueGrey.shade600;
      case IncidentPriority.medium:
        return Colors.blue.shade700;
      case IncidentPriority.high:
        return Colors.deepOrange.shade700;
      case IncidentPriority.urgent:
        return Colors.red.shade700;
    }
  }
}

class StatusChip extends StatelessWidget {
  final IncidentStatus status;

  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return _Pill(
      label: status.label,
      color: status.color,
      icon: status.icon,
    );
  }
}

class PriorityChip extends StatelessWidget {
  final IncidentPriority priority;

  const PriorityChip({super.key, required this.priority});

  @override
  Widget build(BuildContext context) {
    return _Pill(
      label: '${priority.label} priority',
      color: priority.color,
      icon: Icons.flag_outlined,
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;

  const _Pill({required this.label, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
