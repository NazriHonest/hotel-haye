import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../resources/resource_config.dart';
import '../resources/resource_screen.dart';

class HotelSettingsScreen extends StatefulWidget {
  const HotelSettingsScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<HotelSettingsScreen> createState() => _HotelSettingsScreenState();
}

class _HotelSettingsScreenState extends State<HotelSettingsScreen> {
  Map<String, dynamic>? hotel;
  bool loading = true;
  String? error;

  static const config = ResourceConfig(
    title: 'Hotel Settings',
    path: '/hotels/me',
    canDelete: false,
    columns: ['name', 'status', 'email'],
    fields: [
      FieldConfig(name: 'name', label: 'Hotel Name', required: true),
      FieldConfig(name: 'slug', label: 'Slug'),
      FieldConfig(name: 'phone', label: 'Phone'),
      FieldConfig(name: 'email', label: 'Email'),
      FieldConfig(name: 'address', label: 'Address', kind: FieldKind.multiline),
      FieldConfig(name: 'timezone', label: 'Timezone'),
      FieldConfig(name: 'currency', label: 'Currency'),
      FieldConfig(name: 'district', label: 'District'),
      FieldConfig(name: 'latitude', label: 'Latitude', kind: FieldKind.number),
      FieldConfig(
        name: 'longitude',
        label: 'Longitude',
        kind: FieldKind.number,
      ),
      FieldConfig(name: 'public_address', label: 'Public Address'),
      FieldConfig(
        name: 'public_description',
        label: 'Public Description',
        kind: FieldKind.multiline,
      ),
      FieldConfig(name: 'public_image_url', label: 'Public Image URL'),
    ],
  );

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      hotel = Map<String, dynamic>.from(
        await widget.api.get('/hotels/me') as Map,
      );
    } on ApiException catch (exception) {
      error = exception.message;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> edit() async {
    final payload = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (context) =>
          ResourceForm(api: widget.api, config: config, row: hotel),
    );
    if (payload == null) return;
    try {
      hotel = Map<String, dynamic>.from(
        await widget.api.patch('/hotels/me', payload) as Map,
      );
      setState(() {});
    } on ApiException catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(exception.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) {
      return Center(
        child: Padding(padding: const EdgeInsets.all(24), child: Text(error!)),
      );
    }
    final row = hotel!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        row['name']?.toString() ?? 'Hotel',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      onPressed: edit,
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: 'Edit',
                    ),
                  ],
                ),
                const Divider(),
                for (final key in [
                  'slug',
                  'status',
                  'email',
                  'phone',
                  'address',
                  'currency',
                  'timezone',
                  'district',
                  'latitude',
                  'longitude',
                  'public_address',
                  'public_description',
                  'public_image_url',
                ])
                  ListTile(
                    dense: true,
                    title: Text(key.replaceAll('_', ' ').toUpperCase()),
                    subtitle: Text(row[key]?.toString() ?? '-'),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
