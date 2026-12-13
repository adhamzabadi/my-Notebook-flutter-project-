import 'package:flutter/material.dart';

import '../models/course.dart';
import '../widgets/course_card.dart';
import 'add_course_page.dart';
import 'course_details_page.dart';

class CoursesPage extends StatefulWidget {
  const CoursesPage({super.key});

  @override
  State<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends State<CoursesPage> {
  final List<Course> courses = [];

  Future<void> openPage(Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => page),
    );
    setState(() {});
  }

  Future<void> addCourse() async {
    final newCourse = await Navigator.push<Course>(
      context,
      MaterialPageRoute(builder: (context) => const AddCoursePage()),
    );
    if (newCourse != null) setState(() => courses.add(newCourse));
  }

  void onDelete(Course course) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete course?'),
        content: Text('"${course.name}" and all its notes will be deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              setState(() => courses.remove(course));
              Navigator.pop(context);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Courses')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Expanded(
                child: courses.isEmpty
                    ? const Center(child: Text('No courses yet.'))
                    : ListView.builder(
                        itemCount: courses.length,
                        itemBuilder: (context, index) {
                          final course = courses[index];
                          return CourseCard(
                            course: course,
                            onTap: () =>
                                openPage(CourseDetailsPage(course: course)),
                            onEdit: () =>
                                openPage(AddCoursePage(course: course)),
                            onDelete: () => onDelete(course),
                          );
                        },
                      ),
              ),
              ElevatedButton(
                onPressed: addCourse,
                child: const Text('Add Course'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
