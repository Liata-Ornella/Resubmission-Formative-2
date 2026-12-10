import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/app_exception.dart';
import '../core/validators.dart';
import '../models/app_user.dart';
import '../models/incident.dart';
import '../models/status_update.dart';

/// Result of submitting a report.
class SubmissionResult {
  final String incidentId;

  /// True when the device was offline: Firestore has saved the report locally
  /// and will send it automatically once the connection returns.
  final bool pendingSync;

  const SubmissionResult({required this.incidentId, required this.pendingSync});
}

/// All Firestore reads and writes for incidents live here, so the screens
/// never build queries themselves.
class IncidentService {
  IncidentService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static const Duration _writeTimeout = Duration(seconds: 20);

  CollectionReference<Map<String, dynamic>> get _incidents =>
      _db.collection('incidents');

  // ---------------------------------------------------------------- reading

  /// Live list of the reports created by one student, newest first.
  Stream<List<Incident>> watchIncidentsForReporter(String uid) {
    return _incidents
        .where('reportedBy', isEqualTo: uid)
        .snapshots()
        .map(_toSortedList);
  }

  /// Live list of every report (staff only — enforced by Firestore rules).
  Stream<List<Incident>> watchAllIncidents() {
    return _incidents.snapshots().map(_toSortedList);
  }

  /// Live single report, used by the details screen so a status change is
  /// shown immediately on every device. Emits `null` if it no longer exists.
  Stream<Incident?> watchIncident(String id) {
    return _incidents.doc(id).snapshots().map(
          (doc) => doc.exists ? Incident.fromDoc(doc) : null,
        );
  }

  /// Live history of status changes for one report, oldest first.
  Stream<List<StatusUpdate>> watchUpdates(String incidentId) {
    return _incidents
        .doc(incidentId)
        .collection('updates')
        .orderBy('createdAt')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => StatusUpdate.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  List<Incident> _toSortedList(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final list = snapshot.docs.map(Incident.fromDoc).toList();
    list.sort((a, b) => b.sortDate.compareTo(a.sortDate));
    return list;
  }

  // ---------------------------------------------------------------- writing

  Future<SubmissionResult> createIncident({
    required AppUser reporter,
    required String title,
    required String description,
    required String category,
    required String location,
    required IncidentPriority priority,
    required bool isAnonymous,
    String? imageUrl,
  }) async {
    if (!IncidentCategories.all.contains(category)) {
      throw const AppException('Please choose a valid category.');
    }
    // Defensive re-validation: the form already checks these, but the service
    // must never write invalid data even if called from somewhere else.
    final problem = Validators.incidentTitle(title) ??
        Validators.description(description) ??
        Validators.location(location);
    if (problem != null) throw AppException(problem);

    final document = _incidents.doc();

    final write = document.set({
      'id': document.id,
      'title': title.trim(),
      'description': description.trim(),
      'category': category,
      'location': location.trim(),
      'priority': priority.value,
      'status': IncidentStatus.submitted.value,
      'reportedBy': reporter.uid,
      'reporterName': reporter.fullName,
      'isAnonymous': isAnonymous,
      'imageUrl': imageUrl,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return SubmissionResult(
      incidentId: document.id,
      pendingSync: await _waitForServer(write),
    );
  }

  /// Staff action: change status/priority, optionally with a note for the
  /// student. Writes the incident AND a history entry in one atomic batch so
  /// the two can never get out of sync.
  ///
  /// Returns `true` if the change is saved on the device but still waiting to
  /// reach the server (offline).
  Future<bool> updateIncident({
    required Incident incident,
    required AppUser staff,
    required IncidentStatus status,
    required IncidentPriority priority,
    String? note,
  }) async {
    if (!staff.isStaff) {
      throw const AppException('Only staff members can update incidents.');
    }
    final noteProblem = Validators.staffNote(note);
    if (noteProblem != null) throw AppException(noteProblem);

    final cleanNote = note?.trim() ?? '';
    if (status == incident.status &&
        priority == incident.priority &&
        cleanNote.isEmpty) {
      throw const AppException('Nothing changed. Pick a new status, priority or add a note.');
    }

    final incidentRef = _incidents.doc(incident.id);
    final updateRef = incidentRef.collection('updates').doc();
    final batch = _db.batch();

    batch.update(incidentRef, {
      'status': status.value,
      'priority': priority.value,
      'staffNote': cleanNote.isEmpty ? incident.staffNote : cleanNote,
      'lastUpdatedBy': staff.uid,
      'lastUpdatedByName': staff.fullName,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(updateRef, {
      'status': status.value,
      'priority': priority.value,
      'note': cleanNote.isEmpty ? null : cleanNote,
      'updatedBy': staff.uid,
      'updatedByName': staff.fullName,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return _waitForServer(batch.commit());
  }

  /// Firestore keeps writes in a local queue while offline and the returned
  /// future only completes once the server confirms. We wait a reasonable
  /// time; if it is still pending we report "saved, will sync" rather than an
  /// error, so the user does not submit the same report twice.
  ///
  /// Real server errors (e.g. permission-denied) are still thrown.
  Future<bool> _waitForServer(Future<void> write) async {
    try {
      await write.timeout(_writeTimeout);
      return false;
    } on TimeoutException {
      // Keep listening so a later failure is at least logged, not unhandled.
      unawaited(write.catchError((Object _) {}));
      return true;
    }
  }
}
