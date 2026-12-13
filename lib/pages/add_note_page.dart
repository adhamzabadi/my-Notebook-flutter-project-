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
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final contentController = TextEditingController();
  NoteType selectedType = NoteType.lecture;
  DateTime? eventDate;

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    if (note != null) {
      titleController.text = note.title;
      contentController.text = note.content;
      selectedType = note.type;
      eventDate = note.eventDate;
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

  void save() {
    if (!formKey.currentState!.validate()) return;

    if (selectedType == NoteType.importantDate && eventDate == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please choose a date')));
      return;
    }

    final note = widget.note;
    if (note == null) {
      widget.course.notes.add(
        Note(
          createdAt: DateTime.now(),
          title: titleController.text.trim(),
          content: contentController.text.trim(),
          type: selectedType,
          eventDate: eventDate,
        ),
      );
    } else {
      note.title = titleController.text.trim();
      note.content = contentController.text.trim();
      note.type = selectedType;
      note.eventDate = eventDate;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.note == null ? 'Add Note' : 'Edit Note'),
      ),
      body: Form(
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
            const SizedBox(height: 16),
            ElevatedButton(onPressed: save, child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}
