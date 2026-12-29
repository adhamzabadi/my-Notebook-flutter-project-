import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'pages/courses_page.dart';
import 'pages/login.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://iumzortmzkfjixcrpzhw.supabase.co',
    publishableKey: 'sb_publishable_VAoYtwo_DwUVrUxdAaRRrA_7-F5XCVH',
  );

  final auth = Supabase.instance.client.auth;
  var userId = auth.currentUser?.id;

  auth.onAuthStateChange.listen(
    (state) {
      final previousId = userId;
      final nextId = state.session?.user.id;
      userId = nextId;
      if (previousId == null || userId == previousId) return;

      final navigator = navigatorKey.currentState;
      if (navigator == null) return;
      navigator.popUntil((route) => route.isFirst);
      navigator.pushReplacement(
        MaterialPageRoute(
          builder: (_) =>
              nextId == null ? const LoginPage() : const CoursesPage(),
        ),
      );
    },
    onError: (_) {
      final context = navigatorKey.currentContext;
      if (context != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not refresh your session.')),
        );
      }
    },
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final session = Supabase.instance.client.auth.currentSession;
    return MaterialApp(
      navigatorKey: navigatorKey,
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
