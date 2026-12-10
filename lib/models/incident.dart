import 'package:cloud_firestore/cloud_firestore.dart';

/// Lifecycle of a report. The [value] strings are what is stored in
/// Firestore; they are kept identical to the first version of the app so
/// existing records still load correctly.
enum IncidentStatus {
  submitted('submitted', 'Submitted'),
  underReview('under review', 'Under review'),
  inProgress('in progress', 'In progress'),
  resolved('resolved', 'Resolved');

  const IncidentStatus(this.value, this.label);

  final String value;
  final String label;

  static IncidentStatus fromValue(Object? value) {
    for (final status in IncidentStatus.values) {
      if (status.value == value) return status;
    }
    return IncidentStatus.submitted;
  }

  /// Short explanation shown to students so they understand each stage.
  String get meaning {
    switch (this) {
      case IncidentStatus.submitted:
        return 'Your report has been received and is waiting for staff.';
      case IncidentStatus.underReview:
        return 'Staff are reviewing the details of the report.';
      case IncidentStatus.inProgress:
        return 'Action is being taken to address the incident.';
      case IncidentStatus.resolved:
        return 'Staff have marked the incident as resolved.';
    }
  }
}

/// How urgent the incident is. Students suggest a priority when reporting;
/// staff can change it while triaging.
enum IncidentPriority {
  low('low', 'Low'),
  medium('medium', 'Medium'),
  high('high', 'High'),
  urgent('urgent', 'Urgent');

  const IncidentPriority(this.value, this.label);

  final String value;
  final String label;

  static IncidentPriority fromValue(Object? value) {
    for (final priority in IncidentPriority.values) {
      if (priority.value == value) return priority;
    }
    return IncidentPriority.medium;
  }
}

class IncidentCategories {
  IncidentCategories._();

  static const List<String> all = [
    'Safety',
    'Security',
    'Health',
    'Infrastructure',
    'Harassment',
    'Other',
  ];
}

/// A single incident report, stored in `incidents/{id}`.
class Incident {
  final String id;
  final String title;
  final String description;
  final String category;
  final String location;
  final IncidentStatus status;
  final IncidentPriority priority;
  final String reportedBy;
  final String reporterName;
  final bool isAnonymous;
  final String? imageUrl;
  final String? staffNote;
  final String? lastUpdatedByName;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Incident({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.location,
    required this.status,
    required this.priority,
    required this.reportedBy,
    required this.reporterName,
    required this.isAnonymous,
    this.imageUrl,
    this.staffNote,
    this.lastUpdatedByName,
    this.createdAt,
    this.updatedAt,
  });

  /// Builds an incident from raw Firestore data. Every field has a safe
  /// default so that a missing or malformed field can never crash the app
  /// (older records, for example, have no `location` or `priority`).
  factory Incident.fromMap(String id, Map<String, dynamic> data) {
    String text(String key, String fallback) {
      final value = data[key];
      return value is String && value.trim().isNotEmpty ? value : fallback;
    }

    String? optionalText(String key) {
      final value = data[key];
      return value is String && value.trim().isNotEmpty ? value : null;
    }

    return Incident(
      id: id,
      title: text('title', 'Untitled incident'),
      description: text('description', 'No description provided.'),
      category: text('category', 'Other'),
      location: text('location', 'Not specified'),
      status: IncidentStatus.fromValue(data['status']),
      priority: IncidentPriority.fromValue(data['priority']),
      reportedBy: text('reportedBy', ''),
      reporterName: text('reporterName', 'Unknown'),
      isAnonymous: data['isAnonymous'] == true,
      imageUrl: optionalText('imageUrl'),
      staffNote: optionalText('staffNote'),
      lastUpdatedByName: optionalText('lastUpdatedByName'),
      createdAt: _toDate(data['createdAt']),
      updatedAt: _toDate(data['updatedAt']),
    );
  }

  factory Incident.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return Incident.fromMap(doc.id, doc.data() ?? const {});
  }

  bool get isOpen => status != IncidentStatus.resolved;
  bool get hasPhoto => imageUrl != null;

  /// What staff see as the reporter. Anonymous reports hide the name.
  String get displayReporter =>
      isAnonymous ? 'Anonymous student' : reporterName;

  /// Short reference students can quote when they contact staff.
  String get reference =>
      id.length <= 6 ? id.toUpperCase() : id.substring(0, 6).toUpperCase();

  /// Sort key: newest first. A record whose server timestamp has not been
  /// written yet (just submitted, still syncing) counts as "now".
  DateTime get sortDate => createdAt ?? DateTime.now();
}

DateTime? _toDate(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
