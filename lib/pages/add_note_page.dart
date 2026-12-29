import 'package:flutter/material.dart';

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

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    if (note != null) {
      _category = note.category;
      _eventDate = note.eventDate;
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
            children: [
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Type'),
                items: categoryItems,
                onChanged: (_) {},
                validator: (value) =>
                    value == null ? 'Select a category' : null,
                onSaved: (value) => _category = value!,
              ),
              TextFormField(
                initialValue: widget.note?.title,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: requiredField,
                onSaved: (value) => _title = value!.trim(),
              ),
              TextFormField(
                initialValue: widget.note?.content,
                decoration: const InputDecoration(labelText: 'Content'),
                validator: requiredField,
                maxLines: 6,
                onSaved: (value) => _content = value!.trim(),
              ),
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
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _submit,
                child: Text(widget.note == null ? 'Add Note' : 'Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
