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
  final _formKey = GlobalKey<FormState>();
  String _name = '';
  String _code = '';
  String _instructor = '';
  String _description = '';

  void _submit() {
    final form = _formKey.currentState!;
    if (!form.validate()) return;
    form.save();

    Navigator.pop(
      context,
      Course(
        id: widget.course?.id,
        name: _name,
        code: _code,
        instructor: _instructor,
        description: _description,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.course;
    return Scaffold(
      appBar: AppBar(
        title: Text(course == null ? 'Add Course' : 'Edit Course'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                initialValue: course?.name,
                decoration: const InputDecoration(labelText: 'Course name'),
                validator: requiredField,
                onSaved: (value) => _name = value!.trim(),
              ),
              TextFormField(
                initialValue: course?.code,
                decoration: const InputDecoration(labelText: 'Course code'),
                validator: requiredField,
                onSaved: (value) => _code = value!.trim(),
              ),
              TextFormField(
                initialValue: course?.instructor,
                decoration: const InputDecoration(labelText: 'Instructor'),
                validator: requiredField,
                onSaved: (value) => _instructor = value!.trim(),
              ),
              TextFormField(
                initialValue: course?.description,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
                maxLines: 3,
                onSaved: (value) => _description = value!.trim(),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _submit,
                child: Text(widget.course == null ? 'Add Course' : 'Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
