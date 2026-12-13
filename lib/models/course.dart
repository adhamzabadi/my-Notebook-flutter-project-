import 'note.dart';

class Course {
  String name;
  String code;
  String instructor;
  String description;
  final List<Note> notes = []; 

  Course({
    required this.name,
    required this.code,
    required this.instructor,
    this.description = '',
  });
}
