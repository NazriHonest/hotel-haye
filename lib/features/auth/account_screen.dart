import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/providers.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  final currentPassword = TextEditingController();
  final newPassword = TextEditingController();
  String? message;
  bool loading = false;

  @override
  void dispose() {
    currentPassword.dispose();
    newPassword.dispose();
    super.dispose();
  }

  Future<void> changePassword() async {
    setState(() {
      loading = true;
      message = null;
    });
    try {
      await ref
          .read(sessionControllerProvider.notifier)
          .changePassword(currentPassword.text, newPassword.text);
      currentPassword.clear();
      newPassword.clear();
      message = 'Password changed';
    } on ApiException catch (exception) {
      message = exception.message;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(sessionControllerProvider).currentUser ?? {};
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user['full_name']?.toString() ?? 'Account',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(user['email']?.toString() ?? ''),
                Text('Role: ${user['role'] ?? '-'}'),
                Text('Hotel ID: ${user['hotel_id'] ?? '-'}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: currentPassword,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Current Password'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: newPassword,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'New Password'),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: loading ? null : changePassword,
          icon: const Icon(Icons.password_outlined),
          label: const Text('Change Password'),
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
