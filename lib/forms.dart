import 'package:flutter/material.dart';

String? requiredField(String? value) {
  if (value == null || value.trim().isEmpty) return 'This field is required';
  return null;
}

final emailRegex = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

String? emailField(String? value) {
  final email = value?.trim() ?? '';
  if (!emailRegex.hasMatch(email)) return 'Enter a valid email';
  return null;
}

String? passwordField(String? value) {
  if (value == null || value.length < 6) return 'At least 6 characters';
  return null;
}

class AppTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final int maxLines;
  final bool isPassword;

  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.maxLines = 1,
    this.isPassword = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        validator: validator,
        maxLines: maxLines,
        obscureText: isPassword,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}
