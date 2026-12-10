import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/error_messages.dart';
import '../models/app_user.dart';
import '../models/incident.dart';
import '../services/incident_service.dart';

/// Shared, live list of incidents for the signed-in user plus the current
/// search/filter selection.
///
/// * Students get only their own reports; staff get every report.
/// * There is ONE Firestore listener for the whole app. The dashboard,
///   statistics and list screen all read from it, so they always show the
///   same numbers and update together when a status changes.
/// * Rebinds automatically when the user signs in, out, or changes role
///   (wired up with `ChangeNotifierProxyProvider` in `main.dart`).
class IncidentProvider extends ChangeNotifier {
  IncidentProvider(this._service);

  final IncidentService _service;
  StreamSubscription<List<Incident>>? _subscription;
  AppUser? _user;
  bool _disposed = false;

  List<Incident> _incidents = const [];
  bool _loading = false;
  String? _error;

  String _query = '';
  String? _category; // null = all categories
  IncidentStatus? _status; // null = all statuses
  IncidentPriority? _priority; // null = all priorities

  // ------------------------------------------------------------- binding

  /// Called by the proxy provider whenever [AuthProvider] changes.
  /// Does nothing if the same user with the same role is already bound.
  void bindUser(AppUser? user) {
    if (user?.uid == _user?.uid && user?.role == _user?.role) return;

    _subscription?.cancel();
    _subscription = null;
    _user = user;
    _incidents = const [];
    _error = null;
    _query = '';
    _category = null;
    _status = null;
    _priority = null;

    if (user == null || user.role == UserRole.unknown) {
      _loading = false;
      return;
    }

    _loading = true;
    final stream = user.isStaff
        ? _service.watchAllIncidents()
        : _service.watchIncidentsForReporter(user.uid);

    _subscription = stream.listen(
      (items) {
        _incidents = items;
        _loading = false;
        _error = null;
        _notify();
      },
      onError: (Object error) {
        _loading = false;
        _error = friendlyError(error);
        _notify();
      },
    );
  }

  /// "Try again" after a loading error.
  void retry() {
    final user = _user;
    _user = null;
    bindUser(user);
    _notify();
  }

  // ------------------------------------------------------------- data

  bool get isLoading => _loading;
  String? get error => _error;
  List<Incident> get all => _incidents;

  int get total => _incidents.length;
  int get openCount => _incidents.where((i) => i.isOpen).length;
  int countByStatus(IncidentStatus status) =>
      _incidents.where((i) => i.status == status).length;

  /// Open reports flagged High or Urgent — shown first to staff.
  List<Incident> get needsAttention => _incidents
      .where(
        (i) =>
            i.isOpen &&
            (i.priority == IncidentPriority.urgent ||
                i.priority == IncidentPriority.high),
      )
      .toList();

  List<Incident> recent(int count) => _incidents.take(count).toList();

  // ------------------------------------------------------------- filters

  String get query => _query;
  String? get category => _category;
  IncidentStatus? get statusFilter => _status;
  IncidentPriority? get priorityFilter => _priority;

  bool get hasActiveFilters =>
      _query.isNotEmpty ||
      _category != null ||
      _status != null ||
      _priority != null;

  List<Incident> get filtered {
    final q = _query.toLowerCase();
    return _incidents.where((incident) {
      final matchesQuery = q.isEmpty ||
          incident.title.toLowerCase().contains(q) ||
          incident.location.toLowerCase().contains(q) ||
          incident.reference.toLowerCase().contains(q) ||
          // Never let staff search by the name of an anonymous reporter.
          (!incident.isAnonymous &&
              incident.reporterName.toLowerCase().contains(q));
      return matchesQuery &&
          (_category == null || incident.category == _category) &&
          (_status == null || incident.status == _status) &&
          (_priority == null || incident.priority == _priority);
    }).toList();
  }

  void setQuery(String value) {
    _query = value.trim();
    _notify();
  }

  void setCategory(String? value) {
    _category = value;
    _notify();
  }

  void setStatusFilter(IncidentStatus? value) {
    _status = value;
    _notify();
  }

  void setPriorityFilter(IncidentPriority? value) {
    _priority = value;
    _notify();
  }

  void clearFilters() {
    _query = '';
    _category = null;
    _status = null;
    _priority = null;
    _notify();
  }

  // ------------------------------------------------------------- lifecycle

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
