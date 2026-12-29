import 'package:flutter/material.dart';

const categoryItems = <DropdownMenuItem<String>>[
  DropdownMenuItem(value: 'Lecture', child: Text('Lecture note')),
  DropdownMenuItem(value: 'Important Date', child: Text('Important date')),
  DropdownMenuItem(value: 'Announcement', child: Text('Announcement')),
  DropdownMenuItem(value: 'Resource', child: Text('Resource')),
  DropdownMenuItem(value: 'General', child: Text('General note')),
];

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirmDelete(
  BuildContext context,
  String title,
  String message,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return confirmed == true;
}

String? requiredField(String? value) {
  if (value == null || value.trim().isEmpty) return 'This field is required';
  return null;
}
