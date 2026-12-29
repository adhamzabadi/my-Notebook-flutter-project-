import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

const noteImagesBucket = 'note-attachments';

Future<String> uploadImage(XFile image) async {
  final supabase = Supabase.instance.client;
  final userId = supabase.auth.currentUser!.id;
  final extension = image.name.split('.').last.toLowerCase();
  final path = '$userId/${DateTime.now().microsecondsSinceEpoch}.$extension';
  final bytes = await image.readAsBytes();
  await supabase.storage.from(noteImagesBucket).uploadBinary(path, bytes);
  return path;
}

bool ownsImage(String path) {
  final userId = Supabase.instance.client.auth.currentUser?.id;
  return userId != null &&
      path.startsWith('$userId/') &&
      path.split('/').length == 2;
}

Future<bool> removeImages(List<String> paths) async {
  if (paths.isEmpty) return true;
  if (!paths.every(ownsImage)) return false;

  try {
    final storage = Supabase.instance.client.storage.from(noteImagesBucket);
    final removed = await storage.remove(paths);
    return removed.length == paths.length;
  } catch (e) {
    return false;
  }
}
