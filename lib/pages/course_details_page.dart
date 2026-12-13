import 'package:flutter/material.dart';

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
  String searchText = '';
  NoteType? selectedType; 
  bool onlyBookmarked = false;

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
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.course;
    final visibleNotes = course.notes.where(isVisible).toList();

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
              Expanded(
                child: visibleNotes.isEmpty
                    ? const Center(child: Text('No notes found.'))
                    : ListView.builder(
                        itemCount: visibleNotes.length,
                        itemBuilder: (context, index) {
                          final note = visibleNotes[index];
                          return NoteCard(
                            note: note,
                            onTap: () => openPage(
                              NoteDetailsPage(course: course, note: note),
                            ),
                            onBookmark: () => setState(
                              () => note.isBookmarked = !note.isBookmarked,
                            ),
                          );
                        },
                      ),
              ),
              ElevatedButton(
                onPressed: () => openPage(AddNotePage(course: course)),
                child: const Text('Add Note'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
