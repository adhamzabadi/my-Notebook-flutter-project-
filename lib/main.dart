import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'pages/courses_page.dart';
import 'pages/login.dart';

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
    final auth = Supabase.instance.client.auth;
    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = auth.currentSession;
        return MaterialApp(
          key: ValueKey(session?.user.id),
          title: 'My Courses Notebook',
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color.fromARGB(255, 16, 39, 172),
            ),
          ),
          home: session == null ? const LoginPage() : const CoursesPage(),
        );
      },
    );
  }
}
