import 'package:flutter/material.dart';

enum NoteType {
  lecture('Lecture note', Icons.menu_book, 'Lecture'),
  importantDate('Important date', Icons.event, 'Important Date'),
  announcement('Announcement', Icons.campaign, 'Announcement'),
  resource('Resource', Icons.link, 'Resource'),
  general('General note', Icons.sticky_note_2, 'General');

  final String label;
  final IconData icon;
  final String category;

  const NoteType(this.label, this.icon, this.category);

  static NoteType fromCategory(String category) {
    final value = category.trim().toLowerCase();
    if (value == 'important') return NoteType.importantDate;
    for (final type in values) {
      if (value == type.category.toLowerCase() ||
          value == type.label.toLowerCase() ||
          value == type.name.toLowerCase()) {
        return type;
      }
    }
    return NoteType.general;
  }
}

class Note {
  final String id;
  final String courseId;
  final DateTime? createdAt;
  final String title;
  final String content;
  final NoteType type;
  final DateTime? eventDate;
  final String? attachmentPath;
  bool isBookmarked;

  Note({
    required this.id,
    required this.courseId,
    required this.createdAt,
    required this.title,
    required this.content,
    required this.type,
    this.eventDate,
    this.isBookmarked = false,
    this.attachmentPath,
  });

  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      id: json['id'],
      courseId: json['course_id'],
      createdAt: DateTime.tryParse(json['created_at'] ?? '')?.toLocal(),
      title: json['title'],
      content: json['content'],
      type: NoteType.fromCategory(json['category']),
      eventDate: DateTime.tryParse(json['event_date'] ?? ''),
      isBookmarked: json['is_bookmarked'] ?? false,
      attachmentPath: json['attachment_path'],
    );
  }
}
