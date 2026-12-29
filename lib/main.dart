import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'pages/courses_page.dart';
import 'pages/login_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://iumzortmzkfjixcrpzhw.supabase.co',
    publishableKey: 'sb_publishable_VAoYtwo_DwUVrUxdAaRRrA_7-F5XCVH',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Stay logged in: open the courses page if a session is saved.
    final session = Supabase.instance.client.auth.currentSession;
    return MaterialApp(
      title: 'My Courses Notebook',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 16, 39, 172),
        ),
      ),
      home: session == null ? const LoginPage() : const CoursesPage(),
    );
  }
}
