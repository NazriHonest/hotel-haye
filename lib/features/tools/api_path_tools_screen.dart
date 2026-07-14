import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../core/api_client.dart';
import '../../shared/formatters.dart';

class ApiPathToolsScreen extends StatefulWidget {
  const ApiPathToolsScreen({
    super.key,
    required this.api,
    required this.tools,
    required this.title,
  });

  final ApiClient api;
  final List<ApiTool> tools;
  final String title;

  @override
  State<ApiPathToolsScreen> createState() => _ApiPathToolsScreenState();
}

class _ApiPathToolsScreenState extends State<ApiPathToolsScreen> {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final compact = MediaQuery.sizeOf(context).width < 600;
    return ColoredBox(
      color: const Color(0xFFF5F7F6),
      child: ListView(
        padding: EdgeInsets.fromLTRB(compact ? 14 : 20, compact ? 16 : 24, compact ? 14 : 20, 48),
        children: [
          Text('Inspect service health and run advanced platform operations.', style: TextStyle(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 20),
          for (final tool in widget.tools) ...[
            ApiToolCard(api: widget.api, tool: tool),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class ApiToolCard extends StatefulWidget {
  const ApiToolCard({super.key, required this.api, required this.tool});

  final ApiClient api;
  final ApiTool tool;

  @override
  State<ApiToolCard> createState() => _ApiToolCardState();
}

class _ApiToolCardState extends State<ApiToolCard> {
  final params = <String, TextEditingController>{};
  late final TextEditingController body;
  bool loading = false;
  String? result;

  @override
  void initState() {
    super.initState();
    for (final name in widget.tool.params) {
      params[name] = TextEditingController();
    }
    body = TextEditingController(text: widget.tool.sampleBody);
  }

  @override
  void dispose() {
    for (final controller in params.values) {
      controller.dispose();
    }
    body.dispose();
    super.dispose();
  }

  Future<void> run() async {
    setState(() {
      loading = true;
      result = null;
    });
    try {
      dynamic response;
      if (widget.tool.isRootHealth) {
        final rootUrl = widget.api.baseUrl.replaceFirst(
          RegExp(r'/api/v1/?$'),
          '',
        );
        final health = await http.get(Uri.parse('$rootUrl/health'));
        response = health.body.isEmpty ? health.statusCode : jsonDecode(health.body);
      } else {
        final path = _resolvedPath();
        final payload = _payload();
        if (widget.tool.method == 'GET') {
          response = await widget.api.get(path);
        } else if (widget.tool.method == 'POST') {
          response = await widget.api.post(path, payload);
        } else if (widget.tool.method == 'PATCH') {
          response = await widget.api.patch(path, payload);
        } else if (widget.tool.method == 'DELETE') {
          response = await widget.api.delete(path);
        } else {
          throw ApiException(400, 'Unsupported method');
        }
      }
      result = const JsonEncoder.withIndent('  ').convert(response);
    } on ApiException catch (exception) {
      result = exception.message;
    } catch (exception) {
      result = exception.toString();
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String _resolvedPath() {
    var path = widget.tool.path;
    for (final entry in params.entries) {
      path = path.replaceAll('{${entry.key}}', entry.value.text.trim());
    }
    return path;
  }

  Map<String, dynamic> _payload() {
    if (widget.tool.method == 'GET' || widget.tool.method == 'DELETE') {
      return const {};
    }
    final raw = body.text.trim();
    if (raw.isEmpty) return const {};
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    throw const FormatException('Body must be a JSON object');
  }

  @override
  Widget build(BuildContext context) {
    final tool = widget.tool;
    return Card(
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(_iconFor(tool.method), color: Theme.of(context).colorScheme.onPrimaryContainer),
        ),
        title: Text(tool.label),
        subtitle: Text('${tool.method} ${tool.displayPath}'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          if (tool.description != null) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(tool.description!),
            ),
            const SizedBox(height: 12),
          ],
          for (final entry in params.entries) ...[
            TextField(
              controller: entry.value,
              decoration: InputDecoration(labelText: titleCase(entry.key)),
            ),
            const SizedBox(height: 10),
          ],
          if (tool.method != 'GET' && tool.method != 'DELETE') ...[
            TextField(
              controller: body,
              minLines: 3,
              maxLines: 8,
              decoration: const InputDecoration(labelText: 'JSON Body'),
            ),
            const SizedBox(height: 10),
          ],
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: loading ? null : run,
              icon: loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.play_arrow),
              label: const Text('Run'),
            ),
          ),
          if (result != null) ...[
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: SelectableText(result!),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  IconData _iconFor(String method) {
    return switch (method) {
      'GET' => Icons.download_outlined,
      'POST' => Icons.add_circle_outline,
      'PATCH' => Icons.edit_outlined,
      'DELETE' => Icons.delete_outline,
      _ => Icons.api_outlined,
    };
  }
}

class ApiTool {
  const ApiTool({
    required this.label,
    required this.method,
    required this.path,
    this.params = const [],
    this.sampleBody = '{}',
    this.description,
    this.isRootHealth = false,
  });

  final String label;
  final String method;
  final String path;
  final List<String> params;
  final String sampleBody;
  final String? description;
  final bool isRootHealth;

  String get displayPath => isRootHealth ? '/health' : path;
}

const platformApiTools = [
  ApiTool(
    label: 'Service Health',
    method: 'GET',
    path: '/health',
    isRootHealth: true,
  ),
  ApiTool(label: 'Audit Logs', method: 'GET', path: '/audit-logs'),
];

const hotelApiTools = [
  ApiTool(
    label: 'Customer Bookings',
    method: 'GET',
    path: '/customers/{customer_id}/bookings',
    params: ['customer_id'],
  ),
  ApiTool(
    label: 'Customer Payments',
    method: 'GET',
    path: '/customers/{customer_id}/payments',
    params: ['customer_id'],
  ),
  ApiTool(
    label: 'Booking Payments',
    method: 'GET',
    path: '/bookings/{booking_id}/payments',
    params: ['booking_id'],
  ),
  ApiTool(
    label: 'Delete Booking',
    method: 'DELETE',
    path: '/bookings/{booking_id}',
    params: ['booking_id'],
  ),
  ApiTool(
    label: 'Create Employee Login',
    method: 'POST',
    path: '/employees/{item_id}/login-account',
    params: ['item_id'],
    sampleBody:
        '{\n  "username": "employee1",\n  "password": "password123",\n  "hotel_role_id": "role-id",\n  "is_active": true\n}',
  ),
  ApiTool(
    label: 'Reset Employee Password',
    method: 'POST',
    path: '/employees/{item_id}/reset-password',
    params: ['item_id'],
    sampleBody: '{\n  "new_password": "password123"\n}',
  ),
  ApiTool(
    label: 'Update Employee Login Status',
    method: 'PATCH',
    path: '/employees/{item_id}/login-status',
    params: ['item_id'],
    sampleBody: '{\n  "is_active": true\n}',
  ),
  ApiTool(
    label: 'Update Employee Hotel Role',
    method: 'PATCH',
    path: '/employees/{item_id}/hotel-role',
    params: ['item_id'],
    sampleBody: '{\n  "hotel_role_id": "role-id"\n}',
  ),
  ApiTool(
    label: 'Delete Salary',
    method: 'DELETE',
    path: '/salaries/{item_id}',
    params: ['item_id'],
  ),
  ApiTool(
    label: 'Public Booking Status',
    method: 'GET',
    path: '/public/bookings/{reference}',
    params: ['reference'],
  ),
  ApiTool(
    label: 'Hotel Role Details',
    method: 'GET',
    path: '/hotel-rbac/roles/{role_id}',
    params: ['role_id'],
  ),
  ApiTool(
    label: 'Set Hotel Role Permissions',
    method: 'PATCH',
    path: '/hotel-rbac/roles/{role_id}/permissions',
    params: ['role_id'],
    sampleBody: '{\n  "permission_ids": ["permission-id"]\n}',
  ),
  ApiTool(
    label: 'Add Permission To Hotel Role',
    method: 'POST',
    path: '/hotel-rbac/roles/{role_id}/permissions/{permission_id}',
    params: ['role_id', 'permission_id'],
  ),
  ApiTool(
    label: 'Remove Permission From Hotel Role',
    method: 'DELETE',
    path: '/hotel-rbac/roles/{role_id}/permissions/{permission_id}',
    params: ['role_id', 'permission_id'],
  ),
  ApiTool(
    label: 'Hotel Role Users',
    method: 'GET',
    path: '/hotel-rbac/roles/{role_id}/users',
    params: ['role_id'],
  ),
  ApiTool(
    label: 'Assign User To Hotel Role',
    method: 'POST',
    path: '/hotel-rbac/roles/{role_id}/users/{user_id}',
    params: ['role_id', 'user_id'],
  ),
  ApiTool(
    label: 'Remove User From Hotel Role',
    method: 'DELETE',
    path: '/hotel-rbac/roles/{role_id}/users/{user_id}',
    params: ['role_id', 'user_id'],
  ),
  ApiTool(
    label: 'Hotel RBAC Users',
    method: 'GET',
    path: '/hotel-rbac/users',
  ),
  ApiTool(
    label: 'Create Hotel RBAC User',
    method: 'POST',
    path: '/hotel-rbac/users',
    sampleBody:
        '{\n  "full_name": "Staff User",\n  "email": "staff@example.com",\n  "username": "staffuser",\n  "phone": null,\n  "password": "password123",\n  "role_id": "role-id"\n}',
  ),
];
