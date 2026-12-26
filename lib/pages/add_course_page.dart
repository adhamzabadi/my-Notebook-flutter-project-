import 'package:flutter/material.dart';

import '../forms.dart';
import '../models/course.dart';

class AddCoursePage extends StatefulWidget {
  final Course? course;

  const AddCoursePage({super.key, this.course});

  @override
  State<AddCoursePage> createState() => _AddCoursePageState();
}

class _AddCoursePageState extends State<AddCoursePage> {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final codeController = TextEditingController();
  final instructorController = TextEditingController();
  final descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final course = widget.course;
    if (course != null) {
      nameController.text = course.name;
      codeController.text = course.code;
      instructorController.text = course.instructor;
      descriptionController.text = course.description;
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    codeController.dispose();
    instructorController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  void save() {
    if (!formKey.currentState!.validate()) return;

    Navigator.pop(
      context,
      Course(
        id: widget.course?.id,
        name: nameController.text.trim(),
        code: codeController.text.trim(),
        instructor: instructorController.text.trim(),
        description: descriptionController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.course == null ? 'Add Course' : 'Edit Course'),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppTextField(
              controller: nameController,
              label: 'Course name',
              validator: requiredField,
            ),
            AppTextField(
              controller: codeController,
              label: 'Course code',
              validator: requiredField,
            ),
            AppTextField(
              controller: instructorController,
              label: 'Instructor',
              validator: requiredField,
            ),
            AppTextField(
              controller: descriptionController,
              label: 'Description (optional)',
              maxLines: 3,
            ),
            ElevatedButton(onPressed: save, child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}
