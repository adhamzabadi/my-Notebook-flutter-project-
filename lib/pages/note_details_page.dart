import 'package:flutter/material.dart';

import '../models/course.dart';
import '../models/note.dart';
import 'add_note_page.dart';

class NoteDetailsPage extends StatefulWidget {
  final Course course;
  final Note note;

  const NoteDetailsPage({super.key, required this.course, required this.note});

  @override
  State<NoteDetailsPage> createState() => _NoteDetailsPageState();
}

class _NoteDetailsPageState extends State<NoteDetailsPage> {
  Future<void> onEdit() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            AddNotePage(course: widget.course, note: widget.note),
      ),
    );
    setState(() {});
  }

  void onDelete() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete note?'),
        content: Text('"${widget.note.title}" will be deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              widget.course.notes.remove(widget.note);
              Navigator.pop(context); 
              Navigator.pop(this.context); 
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final note = widget.note;
    final created = note.createdAt;
    final event = note.eventDate;

    return Scaffold(
      appBar: AppBar(
        title: Text(note.type.label),
        actions: [
          IconButton(
            icon: Icon(
              note.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
            ),
            onPressed: () =>
                setState(() => note.isBookmarked = !note.isBookmarked),
          ),
          IconButton(icon: const Icon(Icons.edit), onPressed: onEdit),
          IconButton(icon: const Icon(Icons.delete), onPressed: onDelete),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            note.title,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text('Created: ${created.day}/${created.month}/${created.year}'),
          if (event != null)
            Text('Event date: ${event.day}/${event.month}/${event.year}'),
          const Divider(height: 32),
          Text(note.content, style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }
}
