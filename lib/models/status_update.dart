import 'package:cloud_firestore/cloud_firestore.dart';

import 'incident.dart';

/// One entry in an incident's history, stored in
/// `incidents/{incidentId}/updates/{updateId}`. Created by staff each time
/// they change the status, so students can follow the progress of a report.
class StatusUpdate {
  final String id;
  final IncidentStatus status;
  final IncidentPriority? priority;
  final String? note;
  final String updatedByName;
  final DateTime? createdAt;

  const StatusUpdate({
    required this.id,
    required this.status,
    required this.updatedByName,
    this.priority,
    this.note,
    this.createdAt,
  });

  factory StatusUpdate.fromMap(String id, Map<String, dynamic> data) {
    final note = data['note'];
    final created = data['createdAt'];

    return StatusUpdate(
      id: id,
      status: IncidentStatus.fromValue(data['status']),
      priority: data['priority'] == null
          ? null
          : IncidentPriority.fromValue(data['priority']),
      note: note is String && note.trim().isNotEmpty ? note.trim() : null,
      updatedByName: data['updatedByName'] as String? ?? 'Campus staff',
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}
