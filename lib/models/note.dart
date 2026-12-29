import 'package:image_picker/image_picker.dart';

class Note {
  final String? id;
  final String courseId;
  final DateTime? createdAt;
  final String title;
  final String content;
  final String category;
  final DateTime? eventDate;
  final String? attachmentPath;
  final XFile? image;
  bool isBookmarked;

  Note({
    this.id,
    required this.courseId,
    this.createdAt,
    required this.title,
    required this.content,
    required this.category,
    this.eventDate,
    this.isBookmarked = false,
    this.attachmentPath,
    this.image,
  });

  String get categoryTitle {
    if (category == 'Lecture') return 'Lecture note';
    if (category == 'General') return 'General note';
    if (category == 'Important Date') return 'Important date';
    return category;
  }

  factory Note.fromJson(Map<String, dynamic> json) {
    const categories = {
      'lecture': 'Lecture',
      'lecture note': 'Lecture',
      'important': 'Important Date',
      'importantdate': 'Important Date',
      'important date': 'Important Date',
      'announcement': 'Announcement',
      'resource': 'Resource',
    };
    final String category = json['category'];
    return Note(
      id: json['id'],
      courseId: json['course_id'],
      createdAt: DateTime.tryParse(json['created_at'] ?? '')?.toLocal(),
      title: json['title'],
      content: json['content'],
      category: categories[category.trim().toLowerCase()] ?? 'General',
      eventDate: DateTime.tryParse(json['event_date'] ?? ''),
      isBookmarked: json['is_bookmarked'] ?? false,
      attachmentPath: json['attachment_path'],
    );
  }
}
