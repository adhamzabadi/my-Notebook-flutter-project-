import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../forms.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = false;

  Future<void> _logout() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      await _supabase.auth.signOut();
    } catch (e) {
      if (mounted) showMessage(context, 'Could not log out. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: const Icon(Icons.email),
            title: Text(_supabase.auth.currentUser?.email ?? ''),
          ),
          ElevatedButton(
            onPressed: _isLoading ? null : _logout,
            child: _isLoading
                ? const CircularProgressIndicator()
                : const Text('Log out'),
          ),
        ],
      ),
    );
  }
}
