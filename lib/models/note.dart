import 'package:flutter/material.dart';

enum NoteType {
  lecture('Lecture note', Icons.menu_book),
  importantDate('Important date', Icons.event),
  announcement('Announcement', Icons.campaign),
  resource('Resource', Icons.link),
  general('General note', Icons.sticky_note_2);

  final String label;
  final IconData icon;

  const NoteType(this.label, this.icon);
}

class Note {
  final DateTime createdAt;
  String title;
  String content;
  NoteType type;
  DateTime? eventDate;
  bool isBookmarked;

  Note({
    required this.createdAt,
    required this.title,
    required this.content,
    required this.type,
    this.eventDate,
    this.isBookmarked = false,
  });
}
