import 'package:flutter/material.dart';

import '../ai_service.dart';
import '../forms.dart';
import '../models/course.dart';
import '../models/note.dart';
import 'note_details_page.dart';

// "Ask your notebook": questions about one course or all courses.
class AiAssistantPage extends StatefulWidget {
  final List<Course> courses;

  const AiAssistantPage({super.key, required this.courses});

  @override
  State<AiAssistantPage> createState() => _AiAssistantPageState();
}

class _AiAssistantPageState extends State<AiAssistantPage> {
  final _questionController = TextEditingController();
  String? _selectedCourseId; // null means all courses
  bool _isLoading = false;
  AiAnswer? _answer;

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final question = _questionController.text.trim();
    if (question.isEmpty) {
      showMessage(context, 'Please write a question.');
      return;
    }

    setState(() {
      _isLoading = true;
      _answer = null;
    });
    try {
      final answer = await askNotebook(question, _selectedCourseId);
      if (mounted) setState(() => _answer = answer);
    } catch (e) {
      if (mounted) showMessage(context, aiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Opens a source note.
  void _openNote(Note note) {
    final course = widget.courses.firstWhere((c) => c.id == note.courseId);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteDetailsPage(course: course, note: note),
      ),
    );
  }

  Widget _result() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    final answer = _answer;
    if (answer == null) {
      return const Center(child: Text('Ask a question about your notes.'));
    }

    return ListView.builder(
      // The first item is the answer, the rest are the source notes.
      itemCount: answer.sources.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(answer.answer, style: const TextStyle(fontSize: 16)),
                if (answer.sources.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Sources',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ],
            ),
          );
        }
        final note = answer.sources[index - 1];
        return ListTile(
          leading: const Icon(Icons.description_outlined),
          title: Text(note.title),
          subtitle: Text(note.categoryTitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _openNote(note),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Assistant')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButton<String?>(
              value: _selectedCourseId,
              isExpanded: true,
              items: [
                const DropdownMenuItem(value: null, child: Text('All courses')),
                for (final course in widget.courses)
                  DropdownMenuItem(value: course.id, child: Text(course.name)),
              ],
              onChanged: (value) => setState(() => _selectedCourseId = value),
            ),
            TextField(
              controller: _questionController,
              decoration: const InputDecoration(
                labelText: 'Your question',
                hintText: 'When is the project submission?',
              ),
              onSubmitted: (_) => _isLoading ? null : _ask(),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isLoading ? null : _ask,
              child: const Text('Ask'),
            ),
            Expanded(child: _result()),
          ],
        ),
      ),
    );
  }
}
