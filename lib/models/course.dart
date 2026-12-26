import 'note.dart';

class Course {
  final String? id;
  final String name;
  final String code;
  final String instructor;
  final String description;
  List<Note> notes = [];

  Course({
    this.id,
    required this.name,
    required this.code,
    required this.instructor,
    this.description = '',
  });

  factory Course.fromJson(Map<String, dynamic> json) {
    return Course(
      id: json['id'],
      name: json['name'],
      code: json['code'],
      instructor: json['instructor'],
      description: json['description'] ?? '',
    );
  }
}
