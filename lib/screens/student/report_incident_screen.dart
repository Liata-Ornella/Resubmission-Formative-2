import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/error_messages.dart';
import '../../core/theme.dart';
import '../../core/validators.dart';
import '../../models/incident.dart';
import '../../providers/auth_provider.dart';
import '../../services/image_upload_service.dart';
import '../../services/incident_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/feedback.dart';
import '../../widgets/status_widgets.dart';

enum _Phase { idle, uploadingPhoto, saving }

/// The incident report form.
///
/// Error handling covered here:
/// * every field is validated, with the first problem shown in a snackbar;
/// * photos are checked for type and size as soon as they are picked;
/// * camera/gallery permission problems show a clear message;
/// * if the photo upload fails the student can still submit without it;
/// * if the device is offline the report is saved locally and synced later;
/// * leaving with unsaved input asks for confirmation;
/// * the back button and submit button are disabled while saving, so a
///   report cannot be submitted twice.
class ReportIncidentScreen extends StatefulWidget {
  const ReportIncidentScreen({super.key});

  @override
  State<ReportIncidentScreen> createState() => _ReportIncidentScreenState();
}

class _ReportIncidentScreenState extends State<ReportIncidentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _picker = ImagePicker();

  String? _category; // must be chosen explicitly
  IncidentPriority _priority = IncidentPriority.medium;
  bool _anonymous = false;
  XFile? _photo;
  Uint8List? _photoBytes; // for the preview; works on phone and web
  _Phase _phase = _Phase.idle;
  bool _dirty = false;
  bool _allowLeave = false;

  bool get _busy => _phase != _Phase.idle;

  @override
  void initState() {
    super.initState();
    _recoverLostPhoto();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------- photos

  /// On Android the system may close the app while the camera is open. The
  /// picked photo is then delivered on the next launch; recover it here.
  Future<void> _recoverLostPhoto() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final response = await _picker.retrieveLostData();
      final file = response.file;
      if (response.isEmpty || file == null) return;
      await _acceptPhoto(file);
    } catch (_) {
      // Nothing to recover — ignore.
    }
  }

  Future<void> _choosePhotoSource() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null) return;

    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 75, // keeps most photos well under the 5 MB limit
      );
      if (picked == null) return; // user cancelled
      await _acceptPhoto(picked);
    } catch (error) {
      if (mounted) AppFeedback.error(context, friendlyError(error));
    }
  }

  Future<void> _acceptPhoto(XFile file) async {
    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (_) {
      if (mounted) {
        AppFeedback.error(context, 'That photo could not be read. Please choose another.');
      }
      return;
    }
    final problem = ImageUploadService.validate(
      path: file.name.contains('.') ? file.name : file.path,
      sizeInBytes: bytes.length,
    );
    if (!mounted) return;
    if (problem != null) {
      AppFeedback.error(context, problem);
      return;
    }
    setState(() {
      _photo = file;
      _photoBytes = bytes;
      _dirty = true;
    });
  }

  void _removePhoto() => setState(() {
        _photo = null;
        _photoBytes = null;
      });

  // ------------------------------------------------------------- submit

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      AppFeedback.error(context, 'Please fix the highlighted fields.');
      return;
    }

    final user = context.read<AuthProvider>().user;
    if (user == null) {
      AppFeedback.error(context, 'Your session has ended. Please log in again.');
      return;
    }
    final incidentService = context.read<IncidentService>();
    final uploader = context.read<ImageUploadService>();

    // 1) Upload the photo first (optional). If it fails, let the student
    //    decide whether to continue without it instead of losing the report.
    String? imageUrl;
    final photo = _photo;
    if (photo != null) {
      setState(() => _phase = _Phase.uploadingPhoto);
      try {
        imageUrl = await uploader.upload(photo);
      } catch (error) {
        if (!mounted) return;
        setState(() => _phase = _Phase.idle);
        final continueWithout = await AppFeedback.confirm(
          context,
          title: 'Photo could not be uploaded',
          message: '${friendlyError(error)}\n\n'
              'You can submit the report now without the photo, or go back and try again.',
          confirmLabel: 'Submit without photo',
          cancelLabel: 'Go back',
        );
        if (!continueWithout || !mounted) return;
      }
    }

    // 2) Save the report in Firestore.
    if (!mounted) return;
    setState(() => _phase = _Phase.saving);
    try {
      final result = await incidentService.createIncident(
        reporter: user,
        title: _titleController.text,
        description: _descriptionController.text,
        category: _category!,
        location: _locationController.text,
        priority: _priority,
        isAnonymous: _anonymous,
        imageUrl: imageUrl,
      );
      if (!mounted) return;
      setState(() {
        _phase = _Phase.idle;
        _allowLeave = true;
      });
      await _showConfirmation(result);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => _phase = _Phase.idle);
      AppFeedback.error(context, friendlyError(error));
    }
  }

  Future<void> _showConfirmation(SubmissionResult result) {
    final reference = result.incidentId.length > 6
        ? result.incidentId.substring(0, 6).toUpperCase()
        : result.incidentId.toUpperCase();

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          result.pendingSync ? Icons.cloud_upload_outlined : Icons.check_circle,
          color: result.pendingSync ? Colors.orange.shade800 : Colors.green,
          size: 48,
        ),
        title: Text(result.pendingSync ? 'Saved on your phone' : 'Report submitted'),
        content: Text(
          result.pendingSync
              ? 'You seem to be offline. Your report (ref. #$reference) is saved on this '
                  'device and will be sent automatically when you reconnect. '
                  'There is no need to submit it again.'
              : 'Thank you. Staff have been notified. Your reference is #$reference — '
                  'you can follow the progress under "My reports".',
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLeave() async {
    if (_busy) return;
    final leave = await AppFeedback.confirm(
      context,
      title: 'Discard this report?',
      message: 'The details you entered will be lost.',
      confirmLabel: 'Discard',
      cancelLabel: 'Keep editing',
      destructive: true,
    );
    if (!leave || !mounted) return;
    setState(() => _allowLeave = true);
    Navigator.pop(context);
  }

  // ------------------------------------------------------------- UI

  String get _phaseLabel {
    switch (_phase) {
      case _Phase.uploadingPhoto:
        return 'Uploading photo…';
      case _Phase.saving:
        return 'Saving report…';
      case _Phase.idle:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final canLeaveFreely = _allowLeave || (!_dirty && !_busy);

    return PopScope<Object?>(
      canPop: canLeaveFreely,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Report an incident')),
        body: Form(
          key: _formKey,
          onChanged: () {
            if (!_dirty) setState(() => _dirty = true);
          },
          child: ListView(
            padding: const EdgeInsets.all(AppTheme.pagePadding),
            children: [
              Text(
                'Fields marked * are required. The more detail you give, the faster staff can act.',
                style: TextStyle(color: Colors.grey.shade700),
              ),
              const SizedBox(height: 16),
              _buildDetailsSection(),
              const SizedBox(height: 16),
              _buildPhotoSection(),
              const SizedBox(height: 16),
              _buildPrivacySection(),
              const SizedBox(height: 24),
              LoadingButton(
                label: 'Submit report',
                icon: Icons.send_outlined,
                loading: _busy,
                loadingLabel: _phaseLabel,
                onPressed: _submit,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailsSection() {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(icon: Icons.edit_note, title: 'What happened?'),
          const SizedBox(height: 12),
          TextFormField(
            controller: _titleController,
            enabled: !_busy,
            maxLength: Validators.titleMax,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            decoration: AppTheme.input(
              label: 'Short title *',
              hint: 'e.g. Broken light in parking lot B',
              icon: Icons.title,
            ),
            validator: Validators.incidentTitle,
          ),
          const SizedBox(height: 4),
          DropdownButtonFormField<String>(
            initialValue: _category,
            isExpanded: true,
            decoration: AppTheme.input(
              label: 'Category *',
              icon: Icons.category_outlined,
            ),
            hint: const Text('Choose a category'),
            items: IncidentCategories.all
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: _busy ? null : (value) => setState(() => _category = value),
            validator: (value) => value == null ? 'Choose a category' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _locationController,
            enabled: !_busy,
            maxLength: Validators.locationMax,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            decoration: AppTheme.input(
              label: 'Where did it happen? *',
              hint: 'e.g. Library, 2nd floor near the stairs',
              icon: Icons.place_outlined,
            ),
            validator: Validators.location,
          ),
          const SizedBox(height: 4),
          TextFormField(
            controller: _descriptionController,
            enabled: !_busy,
            minLines: 4,
            maxLines: 8,
            maxLength: Validators.descriptionMax,
            textCapitalization: TextCapitalization.sentences,
            decoration: AppTheme.input(
              label: 'Description *',
              hint: 'What happened, when, and is anyone affected?',
            ),
            validator: Validators.description,
          ),
          const SizedBox(height: 8),
          const Text(
            'How urgent is it?',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: IncidentPriority.values.map((priority) {
              return ChoiceChip(
                label: Text(priority.label),
                selected: _priority == priority,
                selectedColor: priority.color.withValues(alpha: 0.18),
                onSelected: _busy
                    ? null
                    : (_) => setState(() {
                          _priority = priority;
                          _dirty = true;
                        }),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoSection() {
    final photoBytes = _photoBytes;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            icon: Icons.photo_camera_outlined,
            title: 'Photo (optional)',
          ),
          const SizedBox(height: 4),
          Text(
            'A photo helps staff understand the problem. JPG, PNG, WEBP or HEIC, up to 5 MB. '
            'Avoid photographing people’s faces where possible.',
            style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
          ),
          const SizedBox(height: 12),
          if (photoBytes == null)
            OutlinedButton.icon(
              onPressed: _busy ? null : _choosePhotoSource,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: const Text('Take photo or choose from gallery'),
            )
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              child: Image.memory(
                photoBytes,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 120,
                  alignment: Alignment.center,
                  color: Colors.grey.shade100,
                  child: const Text('Preview unavailable'),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _choosePhotoSource,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Change'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _removePhoto,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Remove'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPrivacySection() {
    return SectionCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(icon: Icons.privacy_tip_outlined, title: 'Privacy'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _anonymous,
            onChanged: _busy
                ? null
                : (value) => setState(() {
                      _anonymous = value;
                      _dirty = true;
                    }),
            title: const Text('Hide my name from staff'),
            subtitle: const Text(
              'Staff will see "Anonymous student". The report stays linked to your '
              'account so you can follow its progress, and so misuse can be investigated.',
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;

  const _SectionTitle({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.seed),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
