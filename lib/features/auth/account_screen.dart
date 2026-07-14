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
    final scheme = Theme.of(context).colorScheme;
    final compact = MediaQuery.sizeOf(context).width < 600;
    return ColoredBox(
      color: const Color(0xFFF5F7F6),
      child: ListView(
        padding: EdgeInsets.fromLTRB(compact ? 14 : 20, compact ? 16 : 24, compact ? 14 : 20, 48),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
        Card(
          child: Padding(
            padding: EdgeInsets.all(compact ? 16 : 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  CircleAvatar(radius: 27, backgroundColor: scheme.primaryContainer, child: Icon(Icons.person_outline, color: scheme.onPrimaryContainer)),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(user['full_name']?.toString() ?? 'Account', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                    Text(user['email']?.toString() ?? '', style: TextStyle(color: scheme.onSurfaceVariant)),
                  ])),
                ]),
                const Divider(height: 28),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Chip(avatar: const Icon(Icons.shield_outlined, size: 17), label: Text('Role: ${user['role'] ?? 'Platform admin'}')),
                  if (user['hotel_id'] != null) Chip(avatar: const Icon(Icons.apartment_outlined, size: 17), label: Text('Hotel: ${user['hotel_id']}')),
                ]),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text('Security', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('Update the password used to access your account.', style: TextStyle(color: scheme.onSurfaceVariant)),
        const SizedBox(height: 14),
        TextField(
          controller: currentPassword,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Current password', prefixIcon: Icon(Icons.lock_outline)),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: newPassword,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'New password', prefixIcon: Icon(Icons.password_outlined)),
        ),
        const SizedBox(height: 18),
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
              ),
            ),
          ),
        ],
      ),
    );
  }
}
