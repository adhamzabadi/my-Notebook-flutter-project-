import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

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
  final _formKey = GlobalKey<FormState>();
  String _title = '';
  String _content = '';
  String _category = 'Lecture';
  DateTime? _eventDate;
  String? _attachmentPath;
  XFile? _image;

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    if (note != null) {
      _category = note.category;
      _eventDate = note.eventDate;
      _attachmentPath = note.attachmentPath;
    }
  }

  Future<void> _pickImage() async {
    try {
      final image = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (mounted && image != null) setState(() => _image = image);
    } catch (e) {
      if (mounted) showMessage(context, 'Could not select the image.');
    }
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _eventDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date != null && mounted) setState(() => _eventDate = date);
  }

  void _submit() {
    final form = _formKey.currentState!;
    if (!form.validate()) return;
    form.save();

    if (_category == 'Important Date' && _eventDate == null) {
      showMessage(context, 'Please choose a date');
      return;
    }

    Navigator.pop(
      context,
      Note(
        id: widget.note?.id,
        courseId: widget.course.id!,
        title: _title,
        content: _content,
        category: _category,
        eventDate: _eventDate,
        attachmentPath: _attachmentPath,
        image: _image,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = _image != null || _attachmentPath != null;
    final date = _eventDate;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.note == null ? 'Add Note' : 'Edit Note'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Type',
                  border: OutlineInputBorder(),
                ),
                items: categoryItems,
                onChanged: (_) {},
                validator: (value) =>
                    value == null ? 'Select a category' : null,
                onSaved: (value) => _category = value!,
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: widget.note?.title,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                validator: requiredField,
                onSaved: (value) => _title = value!.trim(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: widget.note?.content,
                decoration: const InputDecoration(
                  labelText: 'Content',
                  border: OutlineInputBorder(),
                ),
                validator: requiredField,
                maxLines: 6,
                onSaved: (value) => _content = value!.trim(),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.event),
                title: Text(
                  date == null
                      ? 'Choose event date'
                      : '${date.day}/${date.month}/${date.year}',
                ),
                onTap: _pickDate,
                trailing: date == null
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _eventDate = null),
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
              ElevatedButton(onPressed: _submit, child: const Text('Save')),
            ],
          ),
        ),
      ),
    );
  }
}
