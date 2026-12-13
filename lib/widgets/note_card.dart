import 'package:flutter/material.dart';

import '../models/note.dart';

class NoteCard extends StatelessWidget {
  final Note note;
  final VoidCallback onTap;
  final VoidCallback onBookmark;

  const NoteCard({
    super.key,
    required this.note,
    required this.onTap,
    required this.onBookmark,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(note.type.icon),
        title: Text(note.title),
        subtitle: Text(note.type.label),
        onTap: onTap,
        trailing: IconButton(
          icon: Icon(
            note.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
          ),
          onPressed: onBookmark,
        ),
      ),
    );
  }
}
