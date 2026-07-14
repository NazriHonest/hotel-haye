import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../shared/formatters.dart';
import '../../shared/network_image_view.dart';
import 'resource_config.dart';

class ResourceScreen extends StatefulWidget {
  const ResourceScreen({super.key, required this.api, required this.config});

  final ApiClient api;
  final ResourceConfig config;

  @override
  State<ResourceScreen> createState() => _ResourceScreenState();
}

class _ResourceScreenState extends State<ResourceScreen> {
  final searchController = TextEditingController();
  String? selectedFilter;
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> rows = [];
  int total = 0;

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
      final response = await widget.api.get(
        widget.config.path,
        query: {
          'page': 1,
          'size': 100,
          if (widget.config.searchParam != null)
            widget.config.searchParam!: searchController.text,
          if (widget.config.filterParam != null)
            widget.config.filterParam!: selectedFilter,
        },
      );
      final items = response is Map
          ? response['items'] as List<dynamic>? ?? []
          : response as List<dynamic>? ?? [];
      total = response is Map
          ? int.tryParse(response['total'].toString()) ?? items.length
          : items.length;
      rows = items
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    } on ApiException catch (exception) {
      error = exception.message;
    } catch (exception) {
      error = exception.toString();
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> save(Map<String, dynamic>? row) async {
    final created = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (context) =>
          ResourceForm(api: widget.api, config: widget.config, row: row),
    );
    if (created == null) return;
    try {
      if (row == null) {
        await widget.api.post(widget.config.path, created);
      } else {
        await widget.api.patch(
          '${widget.config.path}/${row['id']}'.replaceAll('//', '/'),
          created,
        );
      }
      await load();
    } on ApiException catch (exception) {
      showError(exception.message);
    }
  }

  Future<void> deleteRow(Map<String, dynamic> row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this record?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.delete(
        '${widget.config.path}/${row['id']}'.replaceAll('//', '/'),
      );
      await load();
    } on ApiException catch (exception) {
      showError(exception.message);
    }
  }

  Future<void> runAction(Map<String, dynamic> row, RowAction action) async {
    try {
      final path = '${widget.config.path}/${row['id']}${action.pathSuffix}'
          .replaceAll('//', '/');
      if (action.method == 'POST') {
        await widget.api.post(path, action.body);
      } else if (action.method == 'PUT') {
        await widget.api.put(path, action.body);
      } else {
        await widget.api.patch(path, action.body);
      }
      await load();
    } on ApiException catch (exception) {
      showError(exception.message);
    }
  }

  void showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final compact = MediaQuery.sizeOf(context).width < 600;
    final horizontal = compact ? 14.0 : 20.0;
    return ColoredBox(
      color: const Color(0xFFF5F7F6),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(horizontal, compact ? 14 : 22, horizontal, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loading ? 'Loading records…' : '$total record${total == 1 ? '' : 's'}',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: loading ? null : load,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refresh',
                ),
                if (widget.config.canCreate) ...[
                  const SizedBox(width: 8),
                  if (compact)
                    IconButton.filled(
                      onPressed: () => save(null),
                      icon: const Icon(Icons.add),
                      tooltip: widget.config.createLabel ?? 'Create',
                    )
                  else
                    FilledButton.icon(
                      onPressed: () => save(null),
                      icon: const Icon(Icons.add),
                      label: Text(widget.config.createLabel ?? 'Create'),
                    ),
                ],
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(horizontal, 6, horizontal, 10),
            child: Row(
              children: [
                if (widget.config.searchParam != null)
                  Expanded(
                    child: TextField(
                      controller: searchController,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        labelText: 'Search',
                      ),
                      onSubmitted: (_) => load(),
                    ),
                  ),
                if (widget.config.searchParam != null &&
                    widget.config.filterParam != null)
                  const SizedBox(width: 8),
                if (widget.config.filterParam != null)
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      initialValue: selectedFilter,
                      decoration: const InputDecoration(labelText: 'Filter'),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('All'),
                        ),
                        ...widget.config.filterOptions.map(
                          (item) => DropdownMenuItem(
                            value: item,
                            child: Text(titleCase(item)),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        selectedFilter = value;
                        load();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(child: buildBody()),
        ],
      ),
    );
  }

  Widget buildBody() {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(error!, textAlign: TextAlign.center),
        ),
      );
    }
    if (rows.isEmpty) return const Center(child: Text('No records found'));
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        MediaQuery.sizeOf(context).width < 600 ? 14 : 20,
        8,
        MediaQuery.sizeOf(context).width < 600 ? 14 : 20,
        48,
      ),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final row = rows[index];
        final isPlatformHotel = widget.config.path == '/platform/hotels';
        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(18, 12, 10, 12),
            leading: isPlatformHotel
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: SizedBox(
                      width: 58,
                      height: 58,
                      child: NetworkImageView(url: row['public_image_url']?.toString()),
                    ),
                  )
                : null,
            title: Text(
              row[widget.config.columns.first]?.toString() ?? '#${row['id']}',
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final column in widget.config.columns.skip(1))
                    Chip(
                      label: Text(
                        '${titleCase(column)}: ${display(row[column])}',
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'details') showDetails(row);
                if (value == 'edit') save(row);
                if (value == 'delete') deleteRow(row);
                for (final action in widget.config.actions) {
                  if (value == action.label) runAction(row, action);
                }
              },
              itemBuilder: (context) => [
                if (widget.config.canDetails)
                  const PopupMenuItem(value: 'details', child: Text('Details')),
                if (widget.config.canEdit)
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                for (final action in widget.config.actions)
                  PopupMenuItem(value: action.label, child: Text(action.label)),
                if (widget.config.canDelete)
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ),
        );
      },
    );
  }

  String display(dynamic value) {
    if (value == null) return '-';
    if (value is num && value.toString().contains('.')) return money(value);
    if (value.toString().contains('T')) return shortDate(value);
    return value.toString();
  }

  Future<void> showDetails(Map<String, dynamic> row) async {
    Map<String, dynamic> details = row;
    try {
      if (widget.config.canDetails) {
        final response = await widget.api.get(
          '${widget.config.path}/${row['id']}'.replaceAll('//', '/'),
        );
        if (response is Map) details = Map<String, dynamic>.from(response);
      }
    } on ApiException catch (exception) {
      showError(exception.message);
      return;
    }
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Details', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            for (final entry in details.entries)
              ListTile(
                dense: true,
                title: Text(titleCase(entry.key)),
                subtitle: Text(entry.value?.toString() ?? '-'),
              ),
          ],
        ),
      ),
    );
  }
}

class ResourceForm extends StatefulWidget {
  const ResourceForm({
    super.key,
    required this.api,
    required this.config,
    this.row,
  });

  final ApiClient api;
  final ResourceConfig config;
  final Map<String, dynamic>? row;

  @override
  State<ResourceForm> createState() => _ResourceFormState();
}

class _ResourceFormState extends State<ResourceForm> {
  final formKey = GlobalKey<FormState>();
  final values = <String, TextEditingController>{};
  final boolValues = <String, bool>{};
  final remoteOptions = <String, List<RemoteOption>>{};
  bool loadingOptions = false;

  bool get isCreate => widget.row == null;

  @override
  void initState() {
    super.initState();
    for (final field in widget.config.fields) {
      final value = widget.row?[field.name];
      if (field.kind == FieldKind.boolean) {
        boolValues[field.name] = value == true;
      } else {
        values[field.name] = TextEditingController(
          text: value is List
              ? value.join('\n')
              : value?.toString() ?? defaultValue(field),
        );
      }
    }
    loadRemoteOptions();
  }

  Future<void> loadRemoteOptions() async {
    final remoteFields = widget.config.fields
        .where((field) => field.kind == FieldKind.remoteSelect)
        .toList();
    if (remoteFields.isEmpty) return;
    setState(() => loadingOptions = true);
    try {
      for (final field in remoteFields) {
        final response = await widget.api.get(
          field.optionEndpoint!,
          query: const {'page': 1, 'size': 100},
        );
        final items = response is Map
            ? response['items'] as List<dynamic>? ?? []
            : response as List<dynamic>? ?? [];
        remoteOptions[field.name] = items.map((item) {
          final row = Map<String, dynamic>.from(item as Map);
          return RemoteOption(
            value: row[field.optionValueKey].toString(),
            label:
                row[field.optionLabelKey]?.toString() ??
                row[field.optionValueKey].toString(),
          );
        }).toList();
        if ((values[field.name]?.text ?? '').isEmpty &&
            (remoteOptions[field.name]?.isNotEmpty ?? false)) {
          values[field.name]!.text = remoteOptions[field.name]!.first.value;
        }
      }
    } finally {
      if (mounted) setState(() => loadingOptions = false);
    }
  }

  @override
  void dispose() {
    for (final controller in values.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String defaultValue(FieldConfig field) {
    if (!isCreate) return '';
    if (field.kind == FieldKind.date) {
      return DateTime.now().toIso8601String().split('T').first;
    }
    if (field.kind == FieldKind.dateTime) {
      return DateTime.now().toIso8601String();
    }
    if (field.options.isNotEmpty) return field.options.first;
    if (field.kind == FieldKind.month) return DateTime.now().month.toString();
    if (field.kind == FieldKind.year) return DateTime.now().year.toString();
    if (field.kind == FieldKind.integer) return '0';
    if (field.kind == FieldKind.number) return '0';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final fields = widget.config.fields
        .where((field) => isCreate || !field.createOnly)
        .toList();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Form(
          key: formKey,
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(
                isCreate
                    ? (widget.config.createLabel ??
                          'Create ${widget.config.title}')
                    : 'Edit ${widget.config.title}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              if (loadingOptions) ...[
                const LinearProgressIndicator(),
                const SizedBox(height: 12),
              ],
              for (final field in fields) ...[
                buildField(field),
                const SizedBox(height: 12),
              ],
              FilledButton.icon(
                onPressed: submit,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildField(FieldConfig field) {
    if (field.kind == FieldKind.boolean) {
      return SwitchListTile(
        title: Text(field.label),
        value: boolValues[field.name] ?? false,
        onChanged: (value) => setState(() => boolValues[field.name] = value),
      );
    }
    if (field.kind == FieldKind.select) {
      return DropdownButtonFormField<String>(
        initialValue: values[field.name]!.text.isEmpty
            ? field.options.first
            : values[field.name]!.text,
        decoration: InputDecoration(labelText: field.label),
        items: field.options
            .map(
              (item) =>
                  DropdownMenuItem(value: item, child: Text(titleCase(item))),
            )
            .toList(),
        onChanged: (value) => values[field.name]!.text = value ?? '',
      );
    }
    if (field.kind == FieldKind.remoteSelect) {
      final options = remoteOptions[field.name] ?? const <RemoteOption>[];
      return DropdownButtonFormField<String>(
        initialValue:
            options.any((item) => item.value == values[field.name]!.text)
            ? values[field.name]!.text
            : options.isNotEmpty
            ? options.first.value
            : null,
        decoration: InputDecoration(labelText: field.label),
        items: options
            .map(
              (item) =>
                  DropdownMenuItem(value: item.value, child: Text(item.label)),
            )
            .toList(),
        validator: (value) {
          if (field.required && (value == null || value.isEmpty)) {
            return '${field.label} is required';
          }
          return null;
        },
        onChanged: (value) => values[field.name]!.text = value ?? '',
      );
    }
    if (field.kind == FieldKind.month) {
      return DropdownButtonFormField<String>(
        initialValue: values[field.name]!.text,
        decoration: InputDecoration(labelText: field.label),
        items: [
          for (var month = 1; month <= 12; month++)
            DropdownMenuItem(
              value: month.toString(),
              child: Text(monthName(month)),
            ),
        ],
        onChanged: (value) => values[field.name]!.text = value ?? '',
      );
    }
    if (field.kind == FieldKind.year) {
      final currentYear = DateTime.now().year;
      return DropdownButtonFormField<String>(
        initialValue: values[field.name]!.text,
        decoration: InputDecoration(labelText: field.label),
        items: [
          for (var year = currentYear - 2; year <= currentYear + 3; year++)
            DropdownMenuItem(
              value: year.toString(),
              child: Text(year.toString()),
            ),
        ],
        onChanged: (value) => values[field.name]!.text = value ?? '',
      );
    }
    if (field.kind == FieldKind.date || field.kind == FieldKind.dateTime) {
      return TextFormField(
        controller: values[field.name],
        readOnly: true,
        decoration: InputDecoration(
          labelText: field.label,
          suffixIcon: const Icon(Icons.calendar_today_outlined),
        ),
        validator: (value) {
          if (field.required && (value == null || value.trim().isEmpty)) {
            return '${field.label} is required';
          }
          return null;
        },
        onTap: () => pickDate(field),
      );
    }
    return TextFormField(
      controller: values[field.name],
      maxLines: field.kind == FieldKind.multiline ? 4 : 1,
      keyboardType:
          field.kind == FieldKind.number || field.kind == FieldKind.integer
          ? TextInputType.number
          : TextInputType.text,
      decoration: InputDecoration(labelText: field.label),
      validator: (value) {
        if (field.required && (value == null || value.trim().isEmpty)) {
          return '${field.label} is required';
        }
        return null;
      },
    );
  }

  Future<void> pickDate(FieldConfig field) async {
    final current =
        DateTime.tryParse(values[field.name]?.text ?? '') ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2200),
    );
    if (picked == null) return;
    final next = DateTime(
      picked.year,
      picked.month,
      picked.day,
      current.hour,
      current.minute,
    );
    values[field.name]!.text = field.kind == FieldKind.date
        ? next.toIso8601String().split('T').first
        : next.toIso8601String();
    setState(() {});
  }

  void submit() {
    if (!formKey.currentState!.validate()) return;
    final payload = <String, dynamic>{};
    for (final field in widget.config.fields) {
      if (!isCreate && field.createOnly) continue;
      if (field.kind == FieldKind.boolean) {
        payload[field.name] = boolValues[field.name] ?? false;
        continue;
      }
      final raw = values[field.name]?.text.trim() ?? '';
      if (raw.isEmpty && !field.required) continue;
      if (field.name == 'permission_codes' ||
          field.name == 'permissions' ||
          field.name == 'role_names' ||
          field.name == 'amenities' ||
          field.name == 'images') {
        payload[field.name] = raw
            .split(RegExp(r'[\n,]'))
            .map((part) => part.trim())
            .where((part) => part.isNotEmpty)
            .toList();
      } else if (field.kind == FieldKind.integer ||
          field.kind == FieldKind.month ||
          field.kind == FieldKind.year) {
        payload[field.name] = int.tryParse(raw) ?? 0;
      } else if (field.kind == FieldKind.number) {
        payload[field.name] = double.tryParse(raw) ?? 0;
      } else {
        payload[field.name] = raw;
      }
    }
    Navigator.of(context).pop(payload);
  }
}

class RemoteOption {
  const RemoteOption({required this.value, required this.label});

  final String value;
  final String label;
}
