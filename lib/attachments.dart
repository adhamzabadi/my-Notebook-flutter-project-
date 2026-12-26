import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _supabase = Supabase.instance.client;
final noteImages = _supabase.storage.from('note-attachments');

bool ownsImage(String path) {
  final userId = _supabase.auth.currentUser?.id;
  return userId != null &&
      path.startsWith('$userId/') &&
      path.split('/').length == 2;
}

Future<String> uploadImage(XFile image) async {
  final userId = _supabase.auth.currentUser!.id;
  final extension = image.name.split('.').last.toLowerCase();
  final path = '$userId/${DateTime.now().microsecondsSinceEpoch}.$extension';
  await noteImages.uploadBinary(path, await image.readAsBytes());
  return path;
}

Future<bool> removeImages(List<String> paths) async {
  if (paths.isEmpty) return true;
  if (!paths.every(ownsImage)) return false;
  try {
    final removed = await noteImages.remove(paths);
    return removed.length == paths.length;
  } catch (e) {
    return false;
  }
}
