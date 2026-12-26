import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../forms.dart';
import '../models/course.dart';
import '../models/note.dart';
import '../widgets/note_card.dart';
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
  String searchText = '';
  NoteType? selectedType;
  bool onlyBookmarked = false;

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
          .order('created_at', ascending: true);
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

  bool isVisible(Note note) {
    final search = searchText.trim().toLowerCase();
    final text = '${note.title}\n${note.content}'.toLowerCase();

    if (!text.contains(search)) return false;
    if (selectedType != null && note.type != selectedType) return false;
    if (onlyBookmarked && !note.isBookmarked) return false;
    return true;
  }

  Future<void> openPage(Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => page),
    );
    if (mounted) await _loadNotes();
  }

  Widget _noteList() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: TextButton(onPressed: _loadNotes, child: Text('$_error Retry')),
      );
    }
    final visibleNotes = widget.course.notes.where(isVisible).toList();
    if (visibleNotes.isEmpty) {
      return const Center(child: Text('No notes found.'));
    }

    return ListView.builder(
      itemCount: visibleNotes.length,
      itemBuilder: (context, index) {
        final note = visibleNotes[index];
        return NoteCard(
          note: note,
          onTap: () =>
              openPage(NoteDetailsPage(course: widget.course, note: note)),
          onBookmark: () => _bookmark(note),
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
            icon: Icon(onlyBookmarked ? Icons.bookmark : Icons.bookmark_border),
            onPressed: () => setState(() => onlyBookmarked = !onlyBookmarked),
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
                onChanged: (value) => setState(() => searchText = value),
                decoration: const InputDecoration(
                  hintText: 'Search notes',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              DropdownButton<NoteType?>(
                value: selectedType,
                isExpanded: true,
                items: [
                  const DropdownMenuItem(value: null, child: Text('All types')),
                  for (final type in NoteType.values)
                    DropdownMenuItem(value: type, child: Text(type.label)),
                ],
                onChanged: (value) => setState(() => selectedType = value),
              ),
              Expanded(child: _noteList()),
              ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : () => openPage(AddNotePage(course: course)),
                child: const Text('Add Note'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
