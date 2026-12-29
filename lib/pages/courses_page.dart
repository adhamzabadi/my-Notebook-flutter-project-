import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../forms.dart';
import '../models/course.dart';
import 'add_course_page.dart';
import 'course_details_page.dart';
import 'important_dates_page.dart';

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

  Future<void> _showProfile() async {
    final logout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Profile'),
        content: ListTile(
          leading: const Icon(Icons.email),
          title: Text(_supabase.auth.currentUser?.email ?? ''),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (mounted && logout == true) await _logout();
  }

  Future<void> _logout() async {
    setState(() => _isLoading = true);
    try {
      await _supabase.auth.signOut();
    } catch (e) {
      if (mounted && _supabase.auth.currentSession != null) {
        showMessage(context, 'Could not log out. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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
          .order('created_at');

      if (!mounted) return;
      setState(() {
        _courses = response.map((json) => Course.fromJson(json)).toList();
      });
    } catch (e) {
      if (!mounted || _supabase.auth.currentSession == null) return;
      if (e is PostgrestException &&
          (e.code == '401' || e.code == 'PGRST301' || e.code == 'PGRST303')) {
        await _logout();
        return;
      }
      setState(() => _error = 'Could not load courses.');
      showMessage(context, _error!);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openCourse(Course course) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CourseDetailsPage(course: course)),
    );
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
        await _supabase.from('courses').insert(data).select('id').single();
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
      final paths = <String>[];
      for (final image in images) {
        paths.add(image['attachment_path']);
      }
      final removed = await removeImages(paths);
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
        return Card(
          child: ListTile(
            title: Text(course.name),
            subtitle: Text('${course.code} • ${course.instructor}'),
            onTap: () => _openCourse(course),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => _addCourse(course),
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () => _deleteCourse(course),
                ),
              ],
            ),
          ),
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
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ImportantDatesPage()),
            ),
          ),
          IconButton(
            tooltip: 'Profile',
            icon: const Icon(Icons.person),
            onPressed: _showProfile,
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
