import 'package:flutter/material.dart';

import '../forms.dart';
import 'courses_page.dart';

// Accounts are created in Supabase, so the app only has a login page.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  void submit() {
    if (!formKey.currentState!.validate()) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const CoursesPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Welcome')),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.menu_book, size: 80, color: Colors.indigo),
            const SizedBox(height: 8),
            const Text(
              'My Courses Notebook',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 32),
            AppTextField(
              controller: emailController,
              label: 'Email',
              validator: emailField,
            ),
            AppTextField(
              controller: passwordController,
              label: 'Password',
              validator: passwordField,
              isPassword: true,
            ),
            ElevatedButton(onPressed: submit, child: const Text('Log in')),
          ],
        ),
      ),
    );
  }
}
