import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../attachments.dart';
import '../forms.dart';
import '../models/course.dart';
import '../models/note.dart';

class AddNotePage extends StatefulWidget {
  final Course course;
  final Note? note;

  const AddNotePage({super.key, required this.course, this.note});

  @override
  State<AddNotePage> createState() => _AddNotePageState();
}

class _AddNotePageState extends State<AddNotePage> {
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final contentController = TextEditingController();
  final _supabase = Supabase.instance.client;
  NoteType selectedType = NoteType.lecture;
  DateTime? eventDate;
  String? _attachmentPath;
  XFile? _image;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    if (note != null) {
      titleController.text = note.title;
      contentController.text = note.content;
      selectedType = note.type;
      eventDate = note.eventDate;
      _attachmentPath = note.attachmentPath;
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final image = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (mounted && image != null) setState(() => _image = image);
    } catch (e) {
      if (mounted) showMessage(context, 'Could not select the image.');
    }
  }

  Future<void> pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: eventDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date != null && mounted) setState(() => eventDate = date);
  }

  Future<void> save() async {
    if (_isSaving || !formKey.currentState!.validate()) return;

    if (selectedType == NoteType.importantDate && eventDate == null) {
      showMessage(context, 'Please choose a date');
      return;
    }

    setState(() => _isSaving = true);
    final note = widget.note;
    String? uploadedPath;
    try {
      if (_image != null) uploadedPath = await uploadImage(_image!);
      if (!mounted) return;

      final data = {
        'title': titleController.text.trim(),
        'content': contentController.text.trim(),
        'category': selectedType.category,
        'event_date': eventDate?.toIso8601String().split('T').first,
        'attachment_path': uploadedPath ?? _attachmentPath,
      };

      final Map<String, dynamic> response;
      if (note == null) {
        response = await _supabase
            .from('notes')
            .insert({...data, 'course_id': widget.course.id!})
            .select()
            .single();
      } else {
        response = await _supabase
            .from('notes')
            .update(data)
            .eq('id', note.id)
            .select()
            .single();
      }

      final savedNote = Note.fromJson(response);
      final oldPath = note?.attachmentPath;
      if (oldPath != null && oldPath != savedNote.attachmentPath) {
        final removed = await removeImages([oldPath]);
        if (mounted && !removed) {
          showMessage(
            context,
            'Note saved, but the old image could not be removed.',
          );
        }
      }
      if (mounted) Navigator.pop(context, savedNote);
    } on PostgrestException {
      if (uploadedPath != null) await removeImages([uploadedPath]);
      if (mounted) showMessage(context, 'Could not save the note.');
    } catch (e) {
      if (!mounted) return;
      final uploadFailed = _image != null && uploadedPath == null;
      showMessage(
        context,
        uploadFailed
            ? 'Could not upload the image.'
            : 'Could not save the note.',
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = _image != null || _attachmentPath != null;
    return PopScope(
      canPop: !_isSaving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.note == null ? 'Add Note' : 'Edit Note'),
        ),
        body: AbsorbPointer(
          absorbing: _isSaving,
          child: Form(
            key: formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DropdownButtonFormField<NoteType>(
                  initialValue: selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Type',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final type in NoteType.values)
                      DropdownMenuItem(value: type, child: Text(type.label)),
                  ],
                  onChanged: (value) => setState(() => selectedType = value!),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: titleController,
                  label: 'Title',
                  validator: requiredField,
                ),
                AppTextField(
                  controller: contentController,
                  label: 'Content',
                  validator: requiredField,
                  maxLines: 6,
                ),
                ListTile(
                  leading: const Icon(Icons.event),
                  title: Text(
                    eventDate == null
                        ? 'Choose event date'
                        : '${eventDate!.day}/${eventDate!.month}/${eventDate!.year}',
                  ),
                  onTap: pickDate,
                  trailing: eventDate == null
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => eventDate = null),
                        ),
                ),
                ListTile(
                  leading: const Icon(Icons.image),
                  title: Text(
                    hasImage ? 'Replace image' : 'Attach image (optional)',
                  ),
                  subtitle: _image == null ? null : Text(_image!.name),
                  onTap: _pickImage,
                  trailing: !hasImage
                      ? null
                      : IconButton(
                          tooltip: 'Remove image',
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() {
                            _image = null;
                            _attachmentPath = null;
                          }),
                        ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _isSaving ? null : save,
                  child: _isSaving
                      ? const CircularProgressIndicator()
                      : const Text('Save'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
