import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../forms.dart';
import '../models/course.dart';
import '../models/note.dart';
import 'add_note_page.dart';
import 'note_details_page.dart';

class CourseDetailsPage extends StatefulWidget {
  final Course course;

  const CourseDetailsPage({super.key, required this.course});

  @override
  State<CourseDetailsPage> createState() => _CourseDetailsPageState();
}

class _CourseDetailsPageState extends State<CourseDetailsPage> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = true;
  String? _error;
  String _searchText = '';
  String? _selectedCategory;
  bool _onlyBookmarked = false;

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  Future<void> _loadNotes() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await _supabase
          .from('notes')
          .select()
          .eq('course_id', widget.course.id!)
          .order('created_at');
      if (!mounted) return;
      setState(() {
        widget.course.notes = response
            .map((json) => Note.fromJson(json))
            .toList();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not load notes.');
      showMessage(context, _error!);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _bookmark(Note note) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    await toggleBookmark(context, note);
    if (mounted) setState(() => _isLoading = false);
  }

  bool _isVisible(Note note) {
    final text = '${note.title}\n${note.content}'.toLowerCase();

    if (!text.contains(_searchText)) return false;
    if (_selectedCategory != null && note.category != _selectedCategory) {
      return false;
    }
    if (_onlyBookmarked && !note.isBookmarked) return false;
    return true;
  }

  Future<void> _addNote() async {
    final note = await Navigator.push<Note>(
      context,
      MaterialPageRoute(builder: (_) => AddNotePage(course: widget.course)),
    );
    if (!mounted || note == null) return;

    setState(() => _isLoading = true);
    String? path;
    try {
      if (note.image != null) path = await uploadImage(note.image!);
      final response = await _supabase
          .from('notes')
          .insert({
            'course_id': note.courseId,
            'title': note.title,
            'content': note.content,
            'category': note.category,
            'event_date': note.eventDate?.toIso8601String().split('T').first,
            'attachment_path': path,
          })
          .select()
          .single();

      if (!mounted) return;
      setState(() => widget.course.notes.add(Note.fromJson(response)));
    } catch (e) {
      if (e is PostgrestException && path != null) await removeImages([path]);
      if (!mounted) return;
      showMessage(
        context,
        note.image != null && path == null
            ? 'Could not upload the image.'
            : 'Could not save the note.',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openNote(Note note) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteDetailsPage(course: widget.course, note: note),
      ),
    );
    if (mounted) await _loadNotes();
  }

  Widget _noteList() {
    const icons = {
      'Lecture': Icons.menu_book,
      'Important Date': Icons.event,
      'Announcement': Icons.campaign,
      'Resource': Icons.link,
      'General': Icons.sticky_note_2,
    };
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: TextButton(onPressed: _loadNotes, child: Text('$_error Retry')),
      );
    }
    final visibleNotes = widget.course.notes.where(_isVisible).toList();
    if (visibleNotes.isEmpty) {
      return const Center(child: Text('No notes found.'));
    }

    return ListView.builder(
      itemCount: visibleNotes.length,
      itemBuilder: (context, index) {
        final note = visibleNotes[index];
        return Card(
          child: ListTile(
            leading: Icon(icons[note.category]),
            title: Text(note.title),
            subtitle: Text(note.categoryTitle),
            onTap: () => _openNote(note),
            trailing: IconButton(
              icon: Icon(
                note.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
              ),
              onPressed: () => _bookmark(note),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.course;

    return Scaffold(
      appBar: AppBar(
        title: Text(course.name),
        actions: [
          IconButton(
            tooltip: 'Show bookmarked only',
            icon: Icon(
              _onlyBookmarked ? Icons.bookmark : Icons.bookmark_border,
            ),
            onPressed: () => setState(() => _onlyBookmarked = !_onlyBookmarked),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              if (course.description.isNotEmpty) Text(course.description),
              const SizedBox(height: 12),
              TextField(
                onChanged: (value) =>
                    setState(() => _searchText = value.trim().toLowerCase()),
                decoration: const InputDecoration(
                  hintText: 'Search notes',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              DropdownButton<String>(
                value: _selectedCategory,
                isExpanded: true,
                items: const [
                  DropdownMenuItem<String>(
                    value: null,
                    child: Text('All types'),
                  ),
                  ...categoryItems,
                ],
                onChanged: (value) => setState(() => _selectedCategory = value),
              ),
              Expanded(child: _noteList()),
              ElevatedButton(
                onPressed: _isLoading ? null : _addNote,
                child: const Text('Add Note'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
