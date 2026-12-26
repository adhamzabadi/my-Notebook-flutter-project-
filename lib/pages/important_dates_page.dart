import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../forms.dart';
import '../models/course.dart';
import '../models/note.dart';
import 'note_details_page.dart';

class ImportantDatesPage extends StatefulWidget {
  const ImportantDatesPage({super.key});

  @override
  State<ImportantDatesPage> createState() => _ImportantDatesPageState();
}

class _ImportantDatesPageState extends State<ImportantDatesPage> {
  final _supabase = Supabase.instance.client;
  List<({Course course, Note note})> _dates = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDates();
  }

  Future<void> _loadDates() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final response = await _supabase
          .from('notes')
          .select('*, courses!inner(*)')
          .eq('courses.user_id', _supabase.auth.currentUser!.id)
          .not('event_date', 'is', null)
          .order('event_date', ascending: true);

      if (!mounted) return;
      setState(() {
        _dates = response
            .map(
              (row) => (
                course: Course.fromJson(row['courses']),
                note: Note.fromJson(row),
              ),
            )
            .toList();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not load important dates.');
      showMessage(context, _error!);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openNote(Course course, Note note) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteDetailsPage(course: course, note: note),
      ),
    );
    if (mounted) await _loadDates();
  }

  Widget _dateList() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: TextButton(onPressed: _loadDates, child: Text('$_error Retry')),
      );
    }
    if (_dates.isEmpty) {
      return const Center(child: Text('No important dates yet.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _dates.length,
      itemBuilder: (context, index) {
        final entry = _dates[index];
        final date = entry.note.eventDate!;
        return Card(
          child: ListTile(
            leading: const Icon(Icons.event),
            title: Text(entry.note.title),
            subtitle: Text(entry.course.name),
            trailing: Text('${date.day}/${date.month}/${date.year}'),
            onTap: () => _openNote(entry.course, entry.note),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Important Dates')),
      body: SafeArea(child: _dateList()),
    );
  }
}
