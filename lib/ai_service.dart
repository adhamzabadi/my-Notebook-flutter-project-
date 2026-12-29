import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/note.dart';

// The answer from "Ask your notebook" and the notes it used.
class AiAnswer {
  final String answer;
  final List<Note> sources;

  AiAnswer({required this.answer, required this.sources});
}

// Calls the "summarize-note" Edge Function, which asks Gemini.
// mode is 'summarize' or 'organize'.
Future<String> askAiAboutNote(String noteId, String mode) async {
  final data = await _callFunction('summarize-note', {
    'note_id': noteId,
    'mode': mode,
  });
  return data['result'];
}

// Calls the "ask-notebook" Edge Function.
// courseId null means all courses.
Future<AiAnswer> askNotebook(String question, String? courseId) async {
  final now = DateTime.now();
  final today =
      '${now.year}-${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';

  final data = await _callFunction('ask-notebook', {
    'question': question,
    'course_id': courseId,
    'today': today,
  });

  final sources = <Note>[];
  for (final json in data['sources']) {
    sources.add(Note.fromJson(json));
  }
  return AiAnswer(answer: data['answer'], sources: sources);
}

// Calls an Edge Function and turns errors into a message for the user.
Future<dynamic> _callFunction(String name, Map<String, dynamic> body) async {
  try {
    final response = await Supabase.instance.client.functions.invoke(
      name,
      body: body,
    );
    return response.data;
  } on FunctionException catch (e) {
    if (e.status == 0) throw Exception('No internet connection.');
    if (e.status == 429) {
      throw Exception('Too many AI requests. Try again in a minute.');
    }
    final details = e.details;
    if (details is Map && details['error'] is String) {
      throw Exception(details['error']);
    }
    throw Exception('The AI service failed. Please try again.');
  }
}

// The message to show the user when an AI call fails.
String aiErrorMessage(Object error) {
  if (error is Exception) {
    return error.toString().replaceFirst('Exception: ', '');
  }
  return 'The AI service failed. Please try again.';
}
