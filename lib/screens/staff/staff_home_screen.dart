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

/// Staff dashboard built around the triage workflow:
/// 1. see the workload at a glance (each count opens the filtered list),
/// 2. deal with high/urgent open reports first,
/// 3. then pick up new submissions.
class StaffHomeScreen extends StatelessWidget {
  const StaffHomeScreen({super.key});

  void _openList(
    BuildContext context, {
    IncidentStatus? status,
    IncidentPriority? priority,
  }) {
    final incidents = context.read<IncidentProvider>();
    incidents.clearFilters();
    if (status != null) incidents.setStatusFilter(status);
    if (priority != null) incidents.setPriorityFilter(priority);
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
        title: const Text('${AppTheme.appName} Staff'),
        actions: const [LogoutButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.pagePadding,
          4,
          AppTheme.pagePadding,
          32,
        ),
        children: [
          Text(
            'Welcome, ${user.firstName}',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap a number to see those incidents.',
            style: TextStyle(color: Colors.grey.shade700),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.9, // tall enough to avoid overflow on small phones
            children: [
              StatCard(
                title: 'Total',
                value: '${incidents.total}',
                icon: Icons.assignment_outlined,
                color: AppTheme.seed,
                onTap: () => _openList(context),
              ),
              StatCard(
                title: 'Open',
                value: '${incidents.openCount}',
                icon: Icons.pending_actions,
                color: Colors.blueGrey.shade700,
                onTap: () => _openList(context),
              ),
              for (final status in IncidentStatus.values)
                StatCard(
                  title: status.label,
                  value: '${incidents.countByStatus(status)}',
                  icon: status.icon,
                  color: status.color,
                  onTap: () => _openList(context, status: status),
                ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _openList(context),
            icon: const Icon(Icons.manage_search),
            label: const Text('Search and manage all incidents'),
          ),
          const SizedBox(height: 8),
          SectionHeader(
            title: 'Needs attention',
            actionLabel: incidents.needsAttention.isEmpty ? null : 'See urgent',
            onAction: () =>
                _openList(context, priority: IncidentPriority.urgent),
          ),
          _buildSection(
            incidents,
            items: incidents.needsAttention.take(3).toList(),
            emptyTitle: 'No high-priority incidents open',
          ),
          SectionHeader(
            title: 'New submissions',
            actionLabel: 'See all',
            onAction: () =>
                _openList(context, status: IncidentStatus.submitted),
          ),
          _buildSection(
            incidents,
            items: incidents.all
                .where((i) => i.status == IncidentStatus.submitted)
                .take(4)
                .toList(),
            emptyTitle: 'All new reports have been picked up',
          ),
        ],
      ),
    );
  }

  Widget _buildSection(
    IncidentProvider incidents, {
    required List<Incident> items,
    required String emptyTitle,
  }) {
    if (incidents.isLoading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (incidents.error != null) {
      return ErrorState(message: incidents.error!, onRetry: incidents.retry);
    }
    if (items.isEmpty) {
      return EmptyState(icon: Icons.task_alt, title: emptyTitle);
    }
    return Column(
      children: items
          .map((incident) => IncidentCard(incident: incident, isStaff: true))
          .toList(),
    );
  }
}
