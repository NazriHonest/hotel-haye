import 'package:flutter/material.dart';

import '../../core/api_client.dart';

class PlatformToolsScreen extends StatefulWidget {
  const PlatformToolsScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<PlatformToolsScreen> createState() => _PlatformToolsScreenState();
}

class _PlatformToolsScreenState extends State<PlatformToolsScreen> {
  final hotelId = TextEditingController();
  final fullName = TextEditingController();
  final username = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();
  final resetUserId = TextEditingController();
  final resetPassword = TextEditingController();
  String? message;
  bool loading = false;

  @override
  void dispose() {
    hotelId.dispose();
    fullName.dispose();
    username.dispose();
    email.dispose();
    phone.dispose();
    password.dispose();
    resetUserId.dispose();
    resetPassword.dispose();
    super.dispose();
  }

  Future<void> createAdmin() async {
    await submit('/platform/hotels/${hotelId.text.trim()}/admin-user', {
      'full_name': fullName.text.trim(),
      'username': username.text.trim(),
      'email': email.text.trim(),
      if (phone.text.trim().isNotEmpty) 'phone': phone.text.trim(),
      'password': password.text,
    });
  }

  Future<void> reset() async {
    await submit('/platform/users/${resetUserId.text.trim()}/reset-password', {
      'new_password': resetPassword.text,
    });
  }

  Future<void> submit(String path, Map<String, dynamic> payload) async {
    setState(() {
      loading = true;
      message = null;
    });
    try {
      final response = await widget.api.post(path, payload);
      message = response.toString();
    } on ApiException catch (exception) {
      message = exception.message;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Create Hotel Admin',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: hotelId,
          decoration: const InputDecoration(labelText: 'Hotel ID'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: fullName,
          decoration: const InputDecoration(labelText: 'Full Name'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: username,
          decoration: const InputDecoration(labelText: 'Username'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: email,
          decoration: const InputDecoration(labelText: 'Email'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: phone,
          decoration: const InputDecoration(labelText: 'Phone'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: password,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Password'),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: loading ? null : createAdmin,
          icon: const Icon(Icons.person_add_alt),
          label: const Text('Create Admin User'),
        ),
        const SizedBox(height: 28),
        Text(
          'Reset User Password',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: resetUserId,
          decoration: const InputDecoration(labelText: 'User ID'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: resetPassword,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'New Password'),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: loading ? null : reset,
          icon: const Icon(Icons.lock_reset),
          label: const Text('Reset Password'),
        ),
        if (message != null) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(message!),
            ),
          ),
        ],
      ],
    );
  }
}
