import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../attachments.dart';
import '../forms.dart';
import '../models/course.dart';
import '../widgets/course_card.dart';
import 'add_course_page.dart';
import 'course_details_page.dart';
import 'important_dates_page.dart';
import 'profile_page.dart';

class CoursesPage extends StatefulWidget {
  const CoursesPage({super.key});

  @override
  State<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends State<CoursesPage> {
  final _supabase = Supabase.instance.client;
  List<Course> _courses = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _supabase
          .from('courses')
          .select()
          .eq('user_id', _supabase.auth.currentUser!.id)
          .order('created_at', ascending: true);

      if (!mounted) return;
      setState(() {
        _courses = response.map((json) => Course.fromJson(json)).toList();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not load courses.');
      showMessage(context, _error!);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _addCourse([Course? original]) async {
    final course = await Navigator.push<Course>(
      context,
      MaterialPageRoute(builder: (_) => AddCoursePage(course: original)),
    );
    if (!mounted || course == null) return;

    setState(() => _isLoading = true);
    try {
      final data = {
        'name': course.name,
        'code': course.code,
        'instructor': course.instructor,
        'description': course.description.isEmpty ? null : course.description,
      };
      if (course.id == null) {
        await _supabase.from('courses').insert(data);
      } else {
        await _supabase
            .from('courses')
            .update(data)
            .eq('id', course.id!)
            .select('id')
            .single();
      }
      if (mounted) await _loadCourses();
    } catch (e) {
      if (mounted) showMessage(context, 'Could not save the course.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteCourse(Course course) async {
    final confirmed = await confirmDelete(
      context,
      'Delete course?',
      '"${course.name}" and all its notes will be deleted.',
    );
    if (!mounted || !confirmed) return;

    setState(() => _isLoading = true);
    try {
      final images = await _supabase
          .from('notes')
          .select('attachment_path')
          .eq('course_id', course.id!)
          .not('attachment_path', 'is', null);
      await _supabase
          .from('courses')
          .delete()
          .eq('id', course.id!)
          .select('id')
          .single();
      final removed = await removeImages(
        images.map((row) => row['attachment_path'] as String).toList(),
      );
      if (!mounted) return;
      if (!removed) {
        showMessage(
          context,
          'Course deleted, but some images could not be removed.',
        );
      }
      await _loadCourses();
    } catch (e) {
      if (mounted) showMessage(context, 'Could not delete the course.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void openPage(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  Widget _courseList() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: TextButton(
          onPressed: _loadCourses,
          child: Text('$_error Retry'),
        ),
      );
    }
    if (_courses.isEmpty) return const Center(child: Text('No courses yet.'));

    return ListView.builder(
      itemCount: _courses.length,
      itemBuilder: (context, index) {
        final course = _courses[index];
        return CourseCard(
          course: course,
          onTap: () => openPage(CourseDetailsPage(course: course)),
          onEdit: () => _addCourse(course),
          onDelete: () => _deleteCourse(course),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Courses'),
        actions: [
          IconButton(
            tooltip: 'Important Dates',
            icon: const Icon(Icons.event),
            onPressed: () => openPage(const ImportantDatesPage()),
          ),
          IconButton(
            tooltip: 'Profile',
            icon: const Icon(Icons.person),
            onPressed: () => openPage(const ProfilePage()),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Expanded(child: _courseList()),
              ElevatedButton(
                onPressed: _isLoading ? null : _addCourse,
                child: const Text('Add Course'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
