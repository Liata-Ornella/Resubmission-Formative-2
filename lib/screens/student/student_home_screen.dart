import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/incident.dart';
import '../../providers/auth_provider.dart';
import '../../providers/incident_provider.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/feedback.dart';
import '../../widgets/incident_card.dart';
import '../../widgets/status_widgets.dart';
import '../shared/incident_list_screen.dart';
import 'report_incident_screen.dart';

/// Student dashboard: a clear primary action ("Report an incident"), a
/// summary of their reports and the most recent ones.
class StudentHomeScreen extends StatelessWidget {
  const StudentHomeScreen({super.key});

  void _openReportForm(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ReportIncidentScreen()),
    );
  }

  void _openList(BuildContext context, {IncidentStatus? status}) {
    final incidents = context.read<IncidentProvider>();
    incidents.clearFilters();
    if (status != null) incidents.setStatusFilter(status);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const IncidentListScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user!;
    final incidents = context.watch<IncidentProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppTheme.appName),
        actions: const [LogoutButton()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openReportForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Report incident'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.pagePadding,
          4,
          AppTheme.pagePadding,
          96, // leave room for the floating button
        ),
        children: [
          Text(
            'Hello, ${user.firstName}',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Saw something unsafe on campus? Let staff know in under a minute.',
            style: TextStyle(color: Colors.grey.shade700),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  title: 'My reports',
                  value: '${incidents.total}',
                  icon: Icons.description_outlined,
                  color: AppTheme.seed,
                  onTap: () => _openList(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  title: 'Open',
                  value: '${incidents.openCount}',
                  icon: Icons.pending_actions,
                  color: IncidentStatus.inProgress.color,
                  onTap: () => _openList(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  title: 'Resolved',
                  value: '${incidents.countByStatus(IncidentStatus.resolved)}',
                  icon: Icons.check_circle_outline,
                  color: IncidentStatus.resolved.color,
                  onTap: () =>
                      _openList(context, status: IncidentStatus.resolved),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const _EmergencyNotice(),
          const SizedBox(height: 8),
          SectionHeader(
            title: 'Recent reports',
            actionLabel: incidents.total > 0 ? 'View all' : null,
            onAction: () => _openList(context),
          ),
          _RecentReports(onReport: () => _openReportForm(context)),
        ],
      ),
    );
  }
}

class _RecentReports extends StatelessWidget {
  final VoidCallback onReport;

  const _RecentReports({required this.onReport});

  @override
  Widget build(BuildContext context) {
    final incidents = context.watch<IncidentProvider>();

    if (incidents.isLoading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (incidents.error != null) {
      return ErrorState(message: incidents.error!, onRetry: incidents.retry);
    }
    if (incidents.total == 0) {
      return EmptyState(
        icon: Icons.assignment_outlined,
        title: 'No reports yet',
        message: 'When you report an incident you can follow its progress here.',
        actionLabel: 'Report an incident',
        onAction: onReport,
      );
    }
    return Column(
      children: incidents
          .recent(3)
          .map((incident) => IncidentCard(incident: incident, isStaff: false))
          .toList(),
    );
  }
}

/// Reminds students that the app is not an emergency line.
class _EmergencyNotice extends StatelessWidget {
  const _EmergencyNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: Colors.red.shade100),
      ),
      child: Row(
        children: [
          Icon(Icons.emergency_outlined, color: Colors.red.shade700),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'In an emergency or if someone is in danger, contact campus security '
              'or emergency services immediately. Reports here are reviewed during staff hours.',
              style: TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
