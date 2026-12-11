import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/event_model.dart';
import '../../services/event_service.dart';

class EventFormDialog extends StatefulWidget {
  const EventFormDialog({
    super.key,
    required this.courses,
    required this.createdBy,
    this.existing,
  });

  final List<CourseModel> courses;
  final String createdBy;
  final EventModel? existing;

  static Future<void> show(
    BuildContext context, {
    required List<CourseModel> courses,
    required String createdBy,
    EventModel? existing,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => EventFormDialog(
        courses: courses,
        createdBy: createdBy,
        existing: existing,
      ),
    );
  }

  @override
  State<EventFormDialog> createState() => _EventFormDialogState();
}

class _EventFormDialogState extends State<EventFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _eventService = EventService();
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;

  late String _courseId;
  late String _type;
  late DateTime _selectedDateTime;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _noteController = TextEditingController(text: existing?.note ?? '');
    _courseId = existing?.courseId ?? widget.courses.first.id;
    _type = existing?.type ?? EventTypes.classSession;
    _selectedDateTime =
        existing?.dateTime ?? DateTime.now().add(const Duration(hours: 1));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (picked == null) return;
    setState(() {
      _selectedDateTime = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _selectedDateTime.hour,
        _selectedDateTime.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
    );
    if (picked == null) return;
    setState(() {
      _selectedDateTime = DateTime(
        _selectedDateTime.year,
        _selectedDateTime.month,
        _selectedDateTime.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final event = EventModel(
        id: widget.existing?.id ?? '',
        courseId: _courseId,
        type: _type,
        title: _titleController.text.trim(),
        dateTime: _selectedDateTime,
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
        createdBy: widget.existing?.createdBy ?? widget.createdBy,
      );

      if (widget.existing == null) {
        await _eventService.createEvent(event);
      } else {
        await _eventService.updateEvent(event);
      }

      if (mounted) {
        Navigator.of(context).pop();
        AppUtils.showSuccessSnackBar(
          context,
          widget.existing == null ? 'Event added.' : 'Event updated.',
        );
      }
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(context, 'Failed to save event.');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Event' : 'Add Event'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _courseId,
                  decoration: const InputDecoration(labelText: 'Course'),
                  items: widget.courses
                      .map(
                        (c) => DropdownMenuItem<String>(
                          value: c.id,
                          child: Text('${c.code} — ${c.name}'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _courseId = value);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'Event type'),
                  items: EventTypes.all
                      .map(
                        (t) => DropdownMenuItem<String>(
                          value: t,
                          child: Text(EventTypes.label(t)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _type = value);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (v) =>
                      AppUtils.validateRequired(v, label: 'Title'),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_today, size: 18),
                        label: Text(AppUtils.formatDate(_selectedDateTime)),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    OutlinedButton.icon(
                      onPressed: _pickTime,
                      icon: const Icon(Icons.access_time, size: 18),
                      label: Text(AppUtils.formatTime(_selectedDateTime)),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _noteController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        PrimaryButton(
          label: isEdit ? 'Update' : 'Add',
          isLoading: _isSaving,
          expand: false,
          onPressed: _save,
        ),
      ],
    );
  }
}
