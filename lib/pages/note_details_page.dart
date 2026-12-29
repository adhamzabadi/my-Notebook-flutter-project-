import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../ai_service.dart';
import '../forms.dart';
import '../models/course.dart';
import '../models/note.dart';
import 'add_note_page.dart';

Future<void> toggleBookmark(BuildContext context, Note note) async {
  try {
    final response = await Supabase.instance.client
        .from('notes')
        .update({'is_bookmarked': !note.isBookmarked})
        .eq('id', note.id!)
        .select('is_bookmarked')
        .single();
    note.isBookmarked = response['is_bookmarked'];
  } catch (e) {
    if (context.mounted) showMessage(context, 'Could not update the bookmark.');
  }
}

class NoteDetailsPage extends StatefulWidget {
  final Course course;
  final Note note;

  const NoteDetailsPage({super.key, required this.course, required this.note});

  @override
  State<NoteDetailsPage> createState() => _NoteDetailsPageState();
}

class _NoteDetailsPageState extends State<NoteDetailsPage> {
  final _supabase = Supabase.instance.client;
  late Note _note;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _note = widget.note;
  }

  Future<void> _bookmark() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    await toggleBookmark(context, _note);
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _editNote() async {
    final edited = await Navigator.push<Note>(
      context,
      MaterialPageRoute(
        builder: (_) => AddNotePage(course: widget.course, note: _note),
      ),
    );
    if (!mounted || edited == null) return;
    await _saveNote(edited);
  }

  // Saves the note to Supabase and shows the saved version.
  Future<void> _saveNote(Note edited) async {
    setState(() => _isLoading = true);
    try {
      final response = await _supabase
          .from('notes')
          .update({
            'title': edited.title,
            'content': edited.content,
            'category': edited.category,
            'event_date': edited.eventDate?.toIso8601String().split('T').first,
          })
          .eq('id', edited.id!)
          .select()
          .single();

      if (!mounted) return;
      setState(() => _note = Note.fromJson(response));
    } catch (e) {
      if (mounted) showMessage(context, 'Could not save the note.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Asks the AI to summarize or organize the note, then shows the result
  // for review. The note only changes if the user presses "Replace note".
  Future<void> _askAi(String mode) async {
    setState(() => _isLoading = true);
    String result;
    try {
      result = await askAiAboutNote(_note.id!, mode);
    } catch (e) {
      if (mounted) {
        showMessage(context, aiErrorMessage(e));
      }
      return;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
    if (!mounted) return;

    final replace = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(mode == 'summarize' ? 'AI summary' : 'AI organized note'),
        content: SingleChildScrollView(child: Text(result)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Replace note'),
          ),
        ],
      ),
    );
    if (!mounted || replace != true) return;

    await _saveNote(
      Note(
        id: _note.id,
        courseId: _note.courseId,
        title: _note.title,
        content: result,
        category: _note.category,
        eventDate: _note.eventDate,
      ),
    );
  }

  Future<void> _deleteNote() async {
    final confirmed = await confirmDelete(
      context,
      'Delete note?',
      '"${_note.title}" will be deleted.',
    );
    if (!mounted || !confirmed) return;

    setState(() => _isLoading = true);
    try {
      await _supabase
          .from('notes')
          .delete()
          .eq('id', _note.id!)
          .select('id')
          .single();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showMessage(context, 'Could not delete the note.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final created = _note.createdAt;
    final event = _note.eventDate;

    return Form(
      canPop: !_isLoading,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_note.categoryTitle),
          actions: [
            PopupMenuButton<String>(
              tooltip: 'AI',
              icon: const Icon(Icons.auto_awesome),
              enabled: !_isLoading,
              onSelected: _askAi,
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'summarize', child: Text('Summarize')),
                PopupMenuItem(value: 'organize', child: Text('Organize')),
              ],
            ),
            IconButton(
              icon: Icon(
                _note.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
              ),
              onPressed: _isLoading ? null : _bookmark,
            ),
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: _isLoading ? null : _editNote,
            ),
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _isLoading ? null : _deleteNote,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_isLoading) const LinearProgressIndicator(),
            Text(
              _note.title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (created != null)
              Text('Created: ${created.day}/${created.month}/${created.year}'),
            if (event != null)
              Text('Event date: ${event.day}/${event.month}/${event.year}'),
            const Divider(height: 32),
            Text(_note.content, style: const TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }
}
