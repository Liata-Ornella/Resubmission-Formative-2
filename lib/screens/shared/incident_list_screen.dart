import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/incident.dart';
import '../../providers/auth_provider.dart';
import '../../providers/incident_provider.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/incident_card.dart';

/// Searchable, filterable list of incidents. Students see only their own
/// reports ("My reports"); staff see every report ("All incidents").
///
/// The list and the filter values come from [IncidentProvider], so the
/// numbers here always match the dashboard.
class IncidentListScreen extends StatefulWidget {
  const IncidentListScreen({super.key});

  @override
  State<IncidentListScreen> createState() => _IncidentListScreenState();
}

class _IncidentListScreenState extends State<IncidentListScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: context.read<IncidentProvider>().query,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearAll(IncidentProvider incidents) {
    _searchController.clear();
    incidents.clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final isStaff = context.watch<AuthProvider>().user?.isStaff ?? false;
    final incidents = context.watch<IncidentProvider>();
    final results = incidents.filtered;

    return Scaffold(
      appBar: AppBar(title: Text(isStaff ? 'All incidents' : 'My reports')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              decoration: AppTheme.input(
                label: 'Search',
                hint: isStaff
                    ? 'Title, location, reference or reporter'
                    : 'Title, location or reference',
                icon: Icons.search,
                suffix: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          incidents.setQuery('');
                        },
                      ),
              ),
              onChanged: incidents.setQuery,
            ),
          ),
          _FilterBar(isStaff: isStaff),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    incidents.isLoading
                        ? 'Loading…'
                        : '${results.length} of ${incidents.total} incident(s)',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ),
                if (incidents.hasActiveFilters)
                  TextButton.icon(
                    onPressed: () => _clearAll(incidents),
                    icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                    label: const Text('Clear filters'),
                  ),
              ],
            ),
          ),
          Expanded(child: _buildResults(incidents, results, isStaff)),
        ],
      ),
    );
  }

  Widget _buildResults(
    IncidentProvider incidents,
    List<Incident> results,
    bool isStaff,
  ) {
    if (incidents.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (incidents.error != null) {
      return SingleChildScrollView(
        child: ErrorState(message: incidents.error!, onRetry: incidents.retry),
      );
    }
    if (incidents.total == 0) {
      return EmptyState(
        icon: Icons.assignment_outlined,
        title: isStaff ? 'No incidents reported yet' : 'You have no reports yet',
      );
    }
    if (results.isEmpty) {
      return SingleChildScrollView(
        child: EmptyState(
          icon: Icons.search_off,
          title: 'No incidents match your search',
          message: 'Try a different word or remove some filters.',
          actionLabel: 'Clear filters',
          onAction: () => _clearAll(incidents),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: results.length,
      itemBuilder: (context, index) =>
          IncidentCard(incident: results[index], isStaff: isStaff),
    );
  }
}

/// Horizontal row of filter drop-downs (status, category and, for staff,
/// priority). Each shows the current choice and can be reset to "All".
class _FilterBar extends StatelessWidget {
  final bool isStaff;

  const _FilterBar({required this.isStaff});

  @override
  Widget build(BuildContext context) {
    final incidents = context.watch<IncidentProvider>();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _FilterMenu<IncidentStatus>(
            label: 'Status',
            selected: incidents.statusFilter,
            options: IncidentStatus.values,
            optionLabel: (s) => s.label,
            onSelected: incidents.setStatusFilter,
          ),
          const SizedBox(width: 8),
          _FilterMenu<String>(
            label: 'Category',
            selected: incidents.category,
            options: IncidentCategories.all,
            optionLabel: (c) => c,
            onSelected: incidents.setCategory,
          ),
          if (isStaff) ...[
            const SizedBox(width: 8),
            _FilterMenu<IncidentPriority>(
              label: 'Priority',
              selected: incidents.priorityFilter,
              options: IncidentPriority.values,
              optionLabel: (p) => p.label,
              onSelected: incidents.setPriorityFilter,
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterMenu<T> extends StatelessWidget {
  final String label;
  final T? selected;
  final List<T> options;
  final String Function(T) optionLabel;
  final void Function(T?) onSelected;

  const _FilterMenu({
    required this.label,
    required this.selected,
    required this.options,
    required this.optionLabel,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final current = selected;
    final active = current != null;

    return PopupMenuButton<int>(
      tooltip: 'Filter by $label',
      // -1 means "All"; otherwise the index into [options].
      onSelected: (index) => onSelected(index < 0 ? null : options[index]),
      itemBuilder: (_) => [
        CheckedPopupMenuItem<int>(
          value: -1,
          checked: !active,
          child: Text('All ${label.toLowerCase()}'),
        ),
        for (var i = 0; i < options.length; i++)
          CheckedPopupMenuItem<int>(
            value: i,
            checked: options[i] == current,
            child: Text(optionLabel(options[i])),
          ),
      ],
      child: Chip(
        avatar: Icon(
          active ? Icons.filter_alt : Icons.filter_alt_outlined,
          size: 18,
        ),
        label: Text(active ? '$label: ${optionLabel(current as T)}' : label),
        backgroundColor: active
            ? AppTheme.seed.withValues(alpha: 0.12)
            : Colors.white,
      ),
    );
  }
}
