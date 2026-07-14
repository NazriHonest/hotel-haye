import 'package:flutter/material.dart';

import '../../core/api_client.dart';

class CreateHotelAdminScreen extends StatefulWidget {
  const CreateHotelAdminScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<CreateHotelAdminScreen> createState() => _CreateHotelAdminScreenState();
}

class _CreateHotelAdminScreenState extends State<CreateHotelAdminScreen> {
  final formKey = GlobalKey<FormState>();
  List<Map<String, dynamic>> hotels = [];
  String? selectedHotelId;
  bool loadingHotels = true;
  final fullName = TextEditingController();
  final username = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();
  bool loading = false;
  bool obscurePassword = true;
  String? message;
  bool success = false;

  @override
  void initState() {
    super.initState();
    loadHotels();
  }

  Future<void> loadHotels() async {
    try {
      final response = await widget.api.get('/platform/hotels', query: {'page': 1, 'size': 100});
      final items = response is Map ? response['items'] as List<dynamic>? ?? [] : response as List<dynamic>? ?? [];
      hotels = items.map((item) => Map<String, dynamic>.from(item as Map)).toList();
      if (hotels.isNotEmpty && selectedHotelId == null) selectedHotelId = hotels.first['id']?.toString();
    } on ApiException catch (exception) {
      message = exception.message;
    } finally {
      if (mounted) setState(() => loadingHotels = false);
    }
  }

  @override
  void dispose() {
    for (final controller in [fullName, username, email, phone, password]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    setState(() {
      loading = true;
      message = null;
    });
    try {
      await widget.api.post('/platform/hotels/$selectedHotelId/admin-user', {
        'full_name': fullName.text.trim(),
        if (username.text.trim().isNotEmpty) 'username': username.text.trim(),
        'email': email.text.trim(),
        if (phone.text.trim().isNotEmpty) 'phone': phone.text.trim(),
        'password': password.text,
      });
      success = true;
      message = 'Hotel administrator created successfully.';
      fullName.clear();
      username.clear();
      email.clear();
      phone.clear();
      password.clear();
    } on ApiException catch (exception) {
      success = false;
      message = exception.message;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _PlatformFormPage(
      icon: Icons.admin_panel_settings_outlined,
      title: 'Create hotel administrator',
      subtitle: 'Give a hotel its first administrative account and secure access.',
      notice: message,
      success: success,
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionLabel('Hotel assignment'),
            DropdownButtonFormField<String>(
              initialValue: selectedHotelId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Hotel', prefixIcon: Icon(Icons.apartment_outlined)),
              items: hotels.map((hotel) => DropdownMenuItem<String>(
                value: hotel['id']?.toString(),
                child: Text('${hotel['name'] ?? 'Hotel'} — ${hotel['district'] ?? 'No location'}', overflow: TextOverflow.ellipsis),
              )).toList(),
              onChanged: loadingHotels ? null : (value) => setState(() => selectedHotelId = value),
              validator: (value) => value == null ? 'Select a hotel' : null,
            ),
            const SizedBox(height: 24),
            _SectionLabel('Administrator details'),
            TextFormField(
              controller: fullName,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              validator: required,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email address',
                prefixIcon: Icon(Icons.mail_outline),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return 'Email is required';
                if (!text.contains('@')) return 'Enter a valid email';
                return null;
              },
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final fields = [
                  TextFormField(
                    controller: username,
                    decoration: const InputDecoration(
                      labelText: 'Username (optional)',
                      prefixIcon: Icon(Icons.alternate_email),
                    ),
                  ),
                  TextFormField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone (optional)',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                ];
                if (constraints.maxWidth < 620) {
                  return Column(children: [fields[0], const SizedBox(height: 14), fields[1]]);
                }
                return Row(children: [Expanded(child: fields[0]), const SizedBox(width: 14), Expanded(child: fields[1])]);
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: password,
              obscureText: obscurePassword,
              decoration: InputDecoration(
                labelText: 'Temporary password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => obscurePassword = !obscurePassword),
                  icon: Icon(obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                ),
              ),
              validator: (value) => (value?.length ?? 0) < 8 ? 'Use at least 8 characters' : null,
              onFieldSubmitted: (_) => submit(),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: loading ? null : submit,
              icon: loading ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.person_add_alt_1),
              label: const Text('Create administrator'),
            ),
          ],
        ),
      ),
    );
  }

  String? required(String? value) => value == null || value.trim().isEmpty ? 'This field is required' : null;
}

class ResetUserPasswordScreen extends StatefulWidget {
  const ResetUserPasswordScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<ResetUserPasswordScreen> createState() => _ResetUserPasswordScreenState();
}

class _ResetUserPasswordScreenState extends State<ResetUserPasswordScreen> {
  final formKey = GlobalKey<FormState>();
  final userId = TextEditingController();
  final password = TextEditingController();
  bool loading = false;
  bool obscurePassword = true;
  bool success = false;
  String? message;

  @override
  void dispose() {
    userId.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    setState(() { loading = true; message = null; });
    try {
      await widget.api.post('/platform/users/${userId.text.trim()}/reset-password', {'new_password': password.text});
      success = true;
      message = 'Password reset successfully. Share it through a secure channel.';
      password.clear();
    } on ApiException catch (exception) {
      success = false;
      message = exception.message;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _PlatformFormPage(
      icon: Icons.lock_reset_outlined,
      title: 'Reset user password',
      subtitle: 'Set a temporary password for any platform user account.',
      notice: message,
      success: success,
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionLabel('Account lookup'),
            TextFormField(
              controller: userId,
              decoration: const InputDecoration(
                labelText: 'User ID',
                prefixIcon: Icon(Icons.person_search_outlined),
                helperText: 'Use the unique ID from the user or audit record.',
              ),
              validator: required,
            ),
            const SizedBox(height: 24),
            _SectionLabel('New credentials'),
            TextFormField(
              controller: password,
              obscureText: obscurePassword,
              decoration: InputDecoration(
                labelText: 'New temporary password',
                prefixIcon: const Icon(Icons.password_outlined),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => obscurePassword = !obscurePassword),
                  icon: Icon(obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                ),
              ),
              validator: (value) => (value?.length ?? 0) < 8 ? 'Use at least 8 characters' : null,
              onFieldSubmitted: (_) => submit(),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: loading ? null : submit,
              icon: loading ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.lock_reset),
              label: const Text('Reset password'),
            ),
          ],
        ),
      ),
    );
  }

  String? required(String? value) => value == null || value.trim().isEmpty ? 'This field is required' : null;
}

class _PlatformFormPage extends StatelessWidget {
  const _PlatformFormPage({required this.icon, required this.title, required this.subtitle, required this.child, this.notice, this.success = false});
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;
  final String? notice;
  final bool success;

  @override
  Widget build(BuildContext context) {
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
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(subtitle, style: TextStyle(color: scheme.onSurfaceVariant)),
                if (notice != null) ...[
                  const SizedBox(height: 20),
                  _Notice(message: notice!, success: success),
                ],
                const SizedBox(height: 20),
                Card(child: Padding(padding: EdgeInsets.all(compact ? 16 : 24), child: child)),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.message, required this.success});
  final String message;
  final bool success;
  @override
  Widget build(BuildContext context) {
    final color = success ? const Color(0xFF166534) : Theme.of(context).colorScheme.error;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: color.withValues(alpha: .08), border: Border.all(color: color.withValues(alpha: .24)), borderRadius: BorderRadius.circular(12)),
      child: Row(children: [Icon(success ? Icons.check_circle_outline : Icons.error_outline, color: color), const SizedBox(width: 10), Expanded(child: Text(message, style: TextStyle(color: color)))]),
    );
  }
}
