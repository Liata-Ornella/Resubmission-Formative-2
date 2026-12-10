import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/error_messages.dart';
import '../../core/formatting.dart';
import '../../core/theme.dart';
import '../../core/validators.dart';
import '../../models/incident.dart';
import '../../models/status_update.dart';
import '../../providers/auth_provider.dart';
import '../../services/incident_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/feedback.dart';
import '../../widgets/status_widgets.dart';

/// Shows ONE incident, live from Firestore.
///
/// The first version received a copy of the data when the screen opened, so a
/// status change was saved but the screen kept showing the old value. Now the
/// screen listens to the document itself: after staff save an update, the
/// status, priority and timeline refresh immediately — on the staff phone and
/// on the student's phone.
class IncidentDetailsScreen extends StatefulWidget {
  final String incidentId;
  final bool isStaff;

  const IncidentDetailsScreen({
    super.key,
    required this.incidentId,
    required this.isStaff,
  });

  @override
  State<IncidentDetailsScreen> createState() => _IncidentDetailsScreenState();
}

class _IncidentDetailsScreenState extends State<IncidentDetailsScreen> {
  // Streams are created once, not on every rebuild, so the screen does not
  // resubscribe (and flash a loader) each time something changes.
  late final Stream<Incident?> _incidentStream;
  late final Stream<List<StatusUpdate>> _updatesStream;

  @override
  void initState() {
    super.initState();
    final service = context.read<IncidentService>();
    _incidentStream = service.watchIncident(widget.incidentId);
    _updatesStream = service.watchUpdates(widget.incidentId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Incident details')),
      body: StreamBuilder<Incident?>(
        stream: _incidentStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: EmptyState(
                icon: Icons.cloud_off_outlined,
                title: 'Could not load this incident',
                message: friendlyError(snapshot.error!),
              ),
            );
          }
          if (!snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final incident = snapshot.data;
          if (incident == null) {
            return const Center(
              child: EmptyState(
                icon: Icons.search_off,
                title: 'This incident no longer exists',
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(AppTheme.pagePadding),
            children: [
              _Header(incident: incident, isStaff: widget.isStaff),
              const SizedBox(height: 16),
              _InfoSection(incident: incident, isStaff: widget.isStaff),
              if (incident.hasPhoto) ...[
                const SizedBox(height: 16),
                _PhotoSection(url: incident.imageUrl!),
              ],
              if (widget.isStaff) ...[
                const SizedBox(height: 16),
                _StaffUpdatePanel(incident: incident),
              ],
              const SizedBox(height: 16),
              _Timeline(incident: incident, updatesStream: _updatesStream),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}

// ------------------------------------------------------------------ header

class _Header extends StatelessWidget {
  final Incident incident;
  final bool isStaff;

  const _Header({required this.incident, required this.isStaff});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          incident.title,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            StatusChip(status: incident.status),
            PriorityChip(priority: incident.priority),
          ],
        ),
        if (!isStaff) ...[
          const SizedBox(height: 10),
          Text(
            incident.status.meaning,
            style: TextStyle(color: Colors.grey.shade700),
          ),
        ],
      ],
    );
  }
}

class _InfoSection extends StatelessWidget {
  final Incident incident;
  final bool isStaff;

  const _InfoSection({required this.incident, required this.isStaff});

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DetailRow(
            icon: Icons.tag,
            label: 'Reference',
            value: '#${incident.reference}',
          ),
          DetailRow(
            icon: Icons.category_outlined,
            label: 'Category',
            value: incident.category,
          ),
          DetailRow(
            icon: Icons.place_outlined,
            label: 'Location',
            value: incident.location,
          ),
          DetailRow(
            icon: Icons.person_outline,
            label: 'Reported by',
            value: isStaff
                ? incident.displayReporter
                : (incident.isAnonymous
                    ? 'You (name hidden from staff)'
                    : 'You'),
          ),
          DetailRow(
            icon: Icons.schedule,
            label: 'Submitted',
            value: formatDateTime(incident.createdAt),
          ),
          if (incident.updatedAt != null &&
              incident.updatedAt != incident.createdAt)
            DetailRow(
              icon: Icons.update,
              label: 'Last update',
              value: formatDateTime(incident.updatedAt),
            ),
          const Divider(height: 24),
          const Text(
            'Description',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(incident.description, style: const TextStyle(fontSize: 15)),
        ],
      ),
    );
  }
}

class _PhotoSection extends StatelessWidget {
  final String url;

  const _PhotoSection({required this.url});

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Attached photo',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            child: Image.network(
              url,
              height: 240,
              width: double.infinity,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const SizedBox(
                  height: 240,
                  child: Center(child: CircularProgressIndicator()),
                );
              },
              errorBuilder: (context, error, stackTrace) => Container(
                height: 120,
                color: Colors.grey.shade100,
                alignment: Alignment.center,
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.broken_image_outlined),
                    SizedBox(height: 6),
                    Text('Photo could not be loaded. Check your connection.'),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ staff

/// Staff workflow: choose the new status and priority, add an optional note
/// that the student will see, then save. Resolving asks for confirmation.
class _StaffUpdatePanel extends StatefulWidget {
  final Incident incident;

  const _StaffUpdatePanel({required this.incident});

  @override
  State<_StaffUpdatePanel> createState() => _StaffUpdatePanelState();
}

class _StaffUpdatePanelState extends State<_StaffUpdatePanel> {
  final _noteController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  late IncidentStatus _status = widget.incident.status;
  late IncidentPriority _priority = widget.incident.priority;
  bool _saving = false;

  @override
  void didUpdateWidget(covariant _StaffUpdatePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Another staff member (or this one) changed the incident: show the
    // latest saved values unless a save is in progress.
    final changed = oldWidget.incident.status != widget.incident.status ||
        oldWidget.incident.priority != widget.incident.priority;
    if (changed && !_saving) {
      _status = widget.incident.status;
      _priority = widget.incident.priority;
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  bool get _hasChanges =>
      _status != widget.incident.status ||
      _priority != widget.incident.priority ||
      _noteController.text.trim().isNotEmpty;

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final staff = context.read<AuthProvider>().user;
    if (staff == null) return;
    final service = context.read<IncidentService>();

    if (_status == IncidentStatus.resolved &&
        widget.incident.status != IncidentStatus.resolved) {
      final ok = await AppFeedback.confirm(
        context,
        title: 'Mark as resolved?',
        message: 'The student will see that this incident has been resolved. '
            'Consider adding a note explaining what was done.',
        confirmLabel: 'Mark resolved',
      );
      if (!ok || !mounted) return;
    }

    setState(() => _saving = true);
    try {
      final pending = await service.updateIncident(
        incident: widget.incident,
        staff: staff,
        status: _status,
        priority: _priority,
        note: _noteController.text,
      );
      if (!mounted) return;
      _noteController.clear();
      if (pending) {
        AppFeedback.info(
          context,
          'You are offline. The update is saved and will sync automatically.',
        );
      } else {
        AppFeedback.success(context, 'Incident updated. The student can now see it.');
      }
    } catch (error) {
      if (mounted) AppFeedback.error(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Update this incident',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            const Text('Status'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: IncidentStatus.values.map((status) {
                return ChoiceChip(
                  avatar: Icon(status.icon, size: 18, color: status.color),
                  label: Text(status.label),
                  selected: _status == status,
                  selectedColor: status.color.withValues(alpha: 0.18),
                  onSelected: _saving
                      ? null
                      : (_) => setState(() => _status = status),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            const Text('Priority'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: IncidentPriority.values.map((priority) {
                return ChoiceChip(
                  label: Text(priority.label),
                  selected: _priority == priority,
                  selectedColor: priority.color.withValues(alpha: 0.18),
                  onSelected: _saving
                      ? null
                      : (_) => setState(() => _priority = priority),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _noteController,
              enabled: !_saving,
              minLines: 2,
              maxLines: 4,
              maxLength: Validators.noteMax,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              decoration: AppTheme.input(
                label: 'Note to the student (optional)',
                hint: 'e.g. Maintenance team scheduled for Monday morning.',
                helper: 'Visible to the student who reported this incident.',
              ),
              validator: Validators.staffNote,
            ),
            const SizedBox(height: 8),
            LoadingButton(
              label: 'Save update',
              icon: Icons.save_outlined,
              loading: _saving,
              loadingLabel: 'Saving…',
              onPressed: _hasChanges ? _save : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ timeline

/// Progress history: "Submitted" plus every staff update, with notes.
class _Timeline extends StatelessWidget {
  final Incident incident;
  final Stream<List<StatusUpdate>> updatesStream;

  const _Timeline({required this.incident, required this.updatesStream});

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Progress',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),
          _TimelineEntry(
            color: IncidentStatus.submitted.color,
            icon: IncidentStatus.submitted.icon,
            title: 'Report submitted',
            subtitle: formatDateTime(incident.createdAt),
          ),
          StreamBuilder<List<StatusUpdate>>(
            stream: updatesStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  'History could not be loaded.',
                  style: TextStyle(color: Colors.grey.shade700),
                );
              }
              final updates = snapshot.data ?? const <StatusUpdate>[];
              if (updates.isEmpty &&
                  snapshot.connectionState != ConnectionState.waiting) {
                return Padding(
                  padding: const EdgeInsets.only(left: 40, top: 4),
                  child: Text(
                    'No staff updates yet.',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                );
              }
              return Column(
                children: updates.map((update) {
                  final priorityText = update.priority == null
                      ? ''
                      : ' • ${update.priority!.label} priority';
                  return _TimelineEntry(
                    color: update.status.color,
                    icon: update.status.icon,
                    title: '${update.status.label}$priorityText',
                    subtitle:
                        '${update.updatedByName} • ${formatDateTime(update.createdAt)}',
                    note: update.note,
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TimelineEntry extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;
  final String? note;

  const _TimelineEntry({
    required this.color,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.note,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(
                  subtitle,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
                if (note != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(note!),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
