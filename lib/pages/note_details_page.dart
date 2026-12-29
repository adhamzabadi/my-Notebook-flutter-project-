import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
  bool _loadingImage = false;
  Uint8List? _image;

  @override
  void initState() {
    super.initState();
    _note = widget.note;
    _loadImage();
  }

  Future<void> _loadImage() async {
    final path = _note.attachmentPath;
    setState(() {
      _image = null;
      _loadingImage = path != null;
    });
    if (path == null) return;

    try {
      if (!ownsImage(path)) throw const StorageException('Invalid image path');
      final image = await _supabase.storage
          .from(noteImagesBucket)
          .download(path);
      if (mounted && _note.attachmentPath == path) {
        setState(() => _image = image);
      }
    } catch (e) {
      if (mounted && _note.attachmentPath == path) {
        showMessage(context, 'Could not download the image.');
      }
    } finally {
      if (mounted && _note.attachmentPath == path) {
        setState(() => _loadingImage = false);
      }
    }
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

    setState(() => _isLoading = true);
    final oldPath = _note.attachmentPath;
    String? uploadedPath;
    try {
      if (edited.image != null) uploadedPath = await uploadImage(edited.image!);
      final response = await _supabase
          .from('notes')
          .update({
            'title': edited.title,
            'content': edited.content,
            'category': edited.category,
            'event_date': edited.eventDate?.toIso8601String().split('T').first,
            'attachment_path': uploadedPath ?? edited.attachmentPath,
          })
          .eq('id', edited.id!)
          .select()
          .single();

      final saved = Note.fromJson(response);
      if (oldPath != null && oldPath != saved.attachmentPath) {
        final removed = await removeImages([oldPath]);
        if (mounted && !removed) {
          showMessage(
            context,
            'Note saved, but the old image could not be removed.',
          );
        }
      }
      if (!mounted) return;
      setState(() => _note = saved);
      if (oldPath != saved.attachmentPath) _loadImage();
    } catch (e) {
      if (e is PostgrestException && uploadedPath != null) {
        await removeImages([uploadedPath]);
      }
      if (!mounted) return;
      showMessage(
        context,
        edited.image != null && uploadedPath == null
            ? 'Could not upload the image.'
            : 'Could not save the note.',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteNote() async {
    final confirmed = await confirmDelete(
      context,
      'Delete note?',
      '"${_note.title}" will be deleted.',
    );
    if (!mounted || !confirmed) return;

    final userId = _supabase.auth.currentUser?.id;
    setState(() => _isLoading = true);
    try {
      final deleted = await _supabase
          .from('notes')
          .delete()
          .eq('id', _note.id!)
          .select('attachment_path')
          .single();
      final path = deleted['attachment_path'];
      if (path != null) {
        final removed = await removeImages([path]);
        if (mounted && !removed) {
          showMessage(
            context,
            'Note deleted, but the image could not be removed.',
          );
        }
      }
      if (mounted && _supabase.auth.currentUser?.id == userId) {
        Navigator.pop(context);
      }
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
            if (_note.attachmentPath != null) ...[
              const SizedBox(height: 16),
              if (_loadingImage)
                const Center(child: CircularProgressIndicator())
              else if (_image == null)
                TextButton(
                  onPressed: _loadImage,
                  child: const Text('Retry image download'),
                )
              else
                Image.memory(
                  _image!,
                  errorBuilder: (context, error, stack) =>
                      const Text('Could not display the image.'),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
