import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../forms.dart';

class LoginPage extends StatefulWidget {
  final bool register;

  const LoginPage({super.key, this.register = false});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading || !formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final email = emailController.text.trim();
    final password = passwordController.text;
    try {
      if (widget.register) {
        final response = await _supabase.auth.signUp(
          email: email,
          password: password,
        );
        if (!mounted) return;
        if (response.session == null) {
          showMessage(
            context,
            'Check your email to confirm your account, then log in.',
          );
          Navigator.pop(context);
        }
      } else {
        final response = await _supabase.auth.signInWithPassword(
          email: email,
          password: password,
        );
        if (mounted && response.session == null) {
          showMessage(context, 'Could not log in.');
        }
      }
    } on AuthException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (e) {
      if (mounted) showMessage(context, 'Could not connect. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.register ? 'Register' : 'Welcome')),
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
            ElevatedButton(
              onPressed: _isLoading ? null : _submit,
              child: _isLoading
                  ? const CircularProgressIndicator()
                  : Text(widget.register ? 'Register' : 'Log in'),
            ),
            if (!widget.register)
              TextButton(
                onPressed: _isLoading
                    ? null
                    : () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const LoginPage(register: true),
                        ),
                      ),
                child: const Text('Register'),
              ),
          ],
        ),
      ),
    );
  }
}
