import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../shared/formatters.dart';
import '../../shared/network_image_view.dart';
import '../resources/resource_config.dart';
import '../resources/resource_screen.dart';

class PlatformHotelsScreen extends StatefulWidget {
  const PlatformHotelsScreen({super.key, required this.api});
  final ApiClient api;
  @override
  State<PlatformHotelsScreen> createState() => _PlatformHotelsScreenState();
}

class _PlatformHotelsScreenState extends State<PlatformHotelsScreen> {
  final search = TextEditingController();
  List<Map<String, dynamic>> hotels = [];
  bool loading = true;
  String? error;
  String filter = 'all';

  @override
  void initState() { super.initState(); load(); }
  @override
  void dispose() { search.dispose(); super.dispose(); }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final response = await widget.api.get('/platform/hotels', query: {'page': 1, 'size': 100});
      final items = response is Map ? response['items'] as List<dynamic>? ?? [] : response as List<dynamic>? ?? [];
      hotels = items.map((item) => Map<String, dynamic>.from(item as Map)).toList();
    } on ApiException catch (e) { error = e.message; }
    finally { if (mounted) setState(() => loading = false); }
  }

  List<Map<String, dynamic>> get visible {
    final query = search.text.trim().toLowerCase();
    return hotels.where((hotel) {
      final matchesFilter = filter == 'all' || hotel['status']?.toString() == filter;
      final text = '${hotel['name']} ${hotel['slug']} ${hotel['district']}'.toLowerCase();
      return matchesFilter && (query.isEmpty || text.contains(query));
    }).toList();
  }

  Future<void> edit([Map<String, dynamic>? hotel]) async {
    final payload = await showModalBottomSheet<Map<String, dynamic>>(
      context: context, isScrollControlled: true,
      builder: (_) => ResourceForm(api: widget.api, config: platformResources.first, row: hotel),
    );
    if (payload == null) return;
    try {
      if (hotel == null) { await widget.api.post('/platform/hotels', payload); }
      else { await widget.api.patch('/platform/hotels/${hotel['id']}', payload); }
      await load();
    } on ApiException catch (e) { if (mounted) _snack(context, e.message); }
  }

  @override
  Widget build(BuildContext context) {
    return _PlatformPage(
      title: 'Platform Hotels',
      child: RefreshIndicator(
        onRefresh: load,
        child: ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 32), children: [
          _SearchBox(controller: search, hint: 'Search hotels...', onChanged: (_) => setState(() {})),
          const SizedBox(height: 12),
          _FilterTabs(
            values: const ['all', 'active', 'suspended'], selected: filter,
            counts: {for (final value in ['all', 'active', 'suspended']) value: value == 'all' ? hotels.length : hotels.where((h) => h['status'] == value).length},
            onSelected: (value) => setState(() => filter = value),
          ),
          const SizedBox(height: 12),
          if (loading) const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator()))
          else if (error != null) _ErrorCard(message: error!, retry: load)
          else if (visible.isEmpty) const _EmptyCard(message: 'No hotels found')
          else for (final hotel in visible) ...[
            _HotelListCard(
              hotel: hotel,
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PlatformHotelDetailsScreen(api: widget.api, hotel: hotel))).then((_) => load()),
            ),
            const SizedBox(height: 10),
          ],
        ]),
      ),
      floatingActionButton: FloatingActionButton(onPressed: () => edit(), child: const Icon(Icons.add)),
    );
  }
}

class PlatformHotelDetailsScreen extends StatefulWidget {
  const PlatformHotelDetailsScreen({super.key, required this.api, required this.hotel});
  final ApiClient api;
  final Map<String, dynamic> hotel;
  @override
  State<PlatformHotelDetailsScreen> createState() => _PlatformHotelDetailsScreenState();
}

class _PlatformHotelDetailsScreenState extends State<PlatformHotelDetailsScreen> {
  late Map<String, dynamic> hotel = widget.hotel;
  bool loading = false;
  int selectedTab = 0;
  List<Map<String, dynamic>> admins = [];
  List<Map<String, dynamic>> activity = [];

  @override
  void initState() {
    super.initState();
    loadDetails();
  }

  Future<void> loadDetails() async {
    setState(() => loading = true);
    final hotelId = hotel['id']?.toString();
    try {
      final detail = await widget.api.get('/platform/hotels/$hotelId');
      if (detail is Map) hotel = Map<String, dynamic>.from(detail);
      final usersResponse = await widget.api.get('/users', query: {'page': 1, 'size': 100});
      final users = usersResponse is Map ? usersResponse['items'] as List<dynamic>? ?? [] : usersResponse as List<dynamic>? ?? [];
      admins = users.map((item) => Map<String, dynamic>.from(item as Map)).where((user) => user['hotel_id']?.toString() == hotelId).toList();
      final logsResponse = await widget.api.get('/audit-logs', query: {'page': 1, 'size': 100});
      final logs = logsResponse is Map ? logsResponse['items'] as List<dynamic>? ?? [] : logsResponse as List<dynamic>? ?? [];
      activity = logs.map((item) => Map<String, dynamic>.from(item as Map)).where((log) {
        final searchable = '${log['resource_id']} ${log['hotel_id']} ${log['details']} ${log['metadata']}'.toLowerCase();
        return searchable.contains((hotelId ?? '').toLowerCase());
      }).toList();
    } on ApiException catch (e) {
      if (mounted) _snack(context, e.message);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> updateStatus(String status) async {
    setState(() => loading = true);
    try {
      hotel = Map<String, dynamic>.from(await widget.api.patch('/platform/hotels/${hotel['id']}/status', {'status': status}) as Map);
    } on ApiException catch (e) { if (mounted) _snack(context, e.message); }
    finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> edit() async {
    final payload = await showModalBottomSheet<Map<String, dynamic>>(context: context, isScrollControlled: true, builder: (_) => ResourceForm(api: widget.api, config: platformResources.first, row: hotel));
    if (payload == null) return;
    try { hotel = Map<String, dynamic>.from(await widget.api.patch('/platform/hotels/${hotel['id']}', payload) as Map); setState(() {}); }
    on ApiException catch (e) { if (mounted) _snack(context, e.message); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F7),
      appBar: AppBar(title: const Text('Hotel Details'), actions: [IconButton(onPressed: edit, icon: const Icon(Icons.edit_outlined))]),
      body: SafeArea(top: false, child: ListView(padding: const EdgeInsets.only(bottom: 56), children: [
        SizedBox(height: 235, child: NetworkImageView(url: hotel['public_image_url']?.toString())),
        Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(hotel['name']?.toString() ?? 'Hotel', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800))), _StatusPill('${hotel['status'] ?? 'active'}')]),
          Text(hotel['slug']?.toString() ?? '', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 6),
          Row(children: [const Icon(Icons.location_on_outlined, size: 17), const SizedBox(width: 4), Expanded(child: Text('${hotel['district'] ?? '-'}, ${hotel['public_address'] ?? hotel['address'] ?? ''}'))]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _MiniMetric(label: 'Rooms', value: '${hotel['room_count'] ?? '-'}')),
            Expanded(child: _MiniMetric(label: 'Staff', value: '${hotel['staff_count'] ?? '-'}')),
            Expanded(child: _MiniMetric(label: 'Currency', value: '${hotel['currency'] ?? '-'}')),
          ]),
          const SizedBox(height: 18),
          _SegmentBar(labels: const ['Overview', 'Stats', 'Admins', 'Activity'], selected: selectedTab, onSelected: (value) => setState(() => selectedTab = value)),
          const SizedBox(height: 14),
          _tabContent(),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: loading ? null : () => updateStatus(hotel['status'] == 'suspended' ? 'active' : 'suspended'), icon: Icon(hotel['status'] == 'suspended' ? Icons.check_circle_outline : Icons.block_outlined), label: Text(hotel['status'] == 'suspended' ? 'Activate hotel' : 'Suspend hotel'))),
        ])),
      ])),
    );
  }

  Widget _tabContent() {
    if (loading) return const Padding(padding: EdgeInsets.all(28), child: Center(child: CircularProgressIndicator()));
    switch (selectedTab) {
      case 1:
        return GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.5,
          children: [
            _HotelStatCard('Rooms', hotel['room_count'] ?? 0, Icons.bed_outlined),
            _HotelStatCard('Staff', hotel['staff_count'] ?? 0, Icons.badge_outlined),
            _HotelStatCard('Admins', admins.length, Icons.admin_panel_settings_outlined),
            _HotelStatCard('Status', titleCase('${hotel['status'] ?? 'active'}'), Icons.monitor_heart_outlined),
          ],
        );
      case 2:
        if (admins.isEmpty) return const _EmptyCard(message: 'No administrators are assigned to this hotel');
        return Card(child: Column(children: [for (var i = 0; i < admins.length; i++) ...[
          ListTile(leading: CircleAvatar(child: Text(_initials('${admins[i]['full_name'] ?? 'A'}'))), title: Text('${admins[i]['full_name'] ?? 'Administrator'}'), subtitle: Text('${admins[i]['email'] ?? '-'}')),
          if (i < admins.length - 1) const Divider(height: 1),
        ]]));
      case 3:
        if (activity.isEmpty) return const _EmptyCard(message: 'No recent activity for this hotel');
        return Card(child: Column(children: [for (var i = 0; i < activity.length; i++) ...[
          _AuditTile(log: activity[i]),
          if (i < activity.length - 1) const Divider(height: 1),
        ]]));
      default:
        return Card(child: Column(children: [
          _DetailLine(Icons.person_outline, 'Hotel owner', hotel['owner_name'] ?? '-'),
          _DetailLine(Icons.email_outlined, 'Email', hotel['email'] ?? '-'),
          _DetailLine(Icons.phone_outlined, 'Phone', hotel['phone'] ?? '-'),
          _DetailLine(Icons.schedule_outlined, 'Timezone', hotel['timezone'] ?? '-'),
          _DetailLine(Icons.public_outlined, 'Public listing', hotel['is_public'] == true ? 'Visible' : 'Hidden'),
        ]));
    }
  }
}

class PlatformUsersScreen extends StatefulWidget {
  const PlatformUsersScreen({super.key, required this.api});
  final ApiClient api;
  @override
  State<PlatformUsersScreen> createState() => _PlatformUsersScreenState();
}

class _PlatformUsersScreenState extends State<PlatformUsersScreen> {
  final search = TextEditingController();
  List<Map<String, dynamic>> users = [];
  bool loading = true;
  String filter = 'all';
  @override
  void initState() { super.initState(); load(); }
  @override
  void dispose() { search.dispose(); super.dispose(); }
  Future<void> load() async {
    setState(() => loading = true);
    try { final r = await widget.api.get('/users', query: {'page': 1, 'size': 100}); final items = r is Map ? r['items'] as List<dynamic>? ?? [] : r as List<dynamic>? ?? []; users = items.map((e) => Map<String, dynamic>.from(e as Map)).toList(); }
    catch (_) {} finally { if (mounted) setState(() => loading = false); }
  }
  List<Map<String, dynamic>> get visible => users.where((u) {
    final text = '${u['full_name']} ${u['email']} ${u['username']}'.toLowerCase();
    final role = u['is_superuser'] == true ? 'platform' : 'hotel';
    return (filter == 'all' || filter == role) && text.contains(search.text.trim().toLowerCase());
  }).toList();
  @override
  Widget build(BuildContext context) => _PlatformPage(title: 'Users', child: RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(14), children: [
    _SearchBox(controller: search, hint: 'Search users...', onChanged: (_) => setState(() {})),
    const SizedBox(height: 12),
    _FilterTabs(values: const ['all', 'platform', 'hotel'], selected: filter, counts: {'all': users.length, 'platform': users.where((u) => u['is_superuser'] == true).length, 'hotel': users.where((u) => u['is_superuser'] != true).length}, onSelected: (v) => setState(() => filter = v)),
    const SizedBox(height: 12),
    if (loading) const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
    else for (final user in visible) ...[
      Card(child: ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), leading: CircleAvatar(backgroundColor: Theme.of(context).colorScheme.primaryContainer, child: Text(_initials('${user['full_name'] ?? 'U'}'))), title: Text('${user['full_name'] ?? 'User'}', style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${user['email'] ?? '-'}'), const SizedBox(height: 5), _StatusPill(user['is_superuser'] == true ? 'Super Admin' : '${user['hotel_name'] ?? 'Hotel User'}')]), trailing: const Icon(Icons.more_vert))),
      const SizedBox(height: 8),
    ],
  ])));
}

class PlatformRolesScreen extends StatefulWidget {
  const PlatformRolesScreen({super.key, required this.api});
  final ApiClient api;
  @override
  State<PlatformRolesScreen> createState() => _PlatformRolesScreenState();
}
class _PlatformRolesScreenState extends State<PlatformRolesScreen> {
  List<Map<String, dynamic>> roles = []; List<Map<String, dynamic>> permissions = []; bool loading = true;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async { setState(() => loading = true); try { final responses = await Future.wait([widget.api.get('/roles'), widget.api.get('/permissions')]); final r = responses[0]; final p = responses[1]; final items = r is Map ? r['items'] as List<dynamic>? ?? [] : r as List<dynamic>? ?? []; final permissionItems = p is Map ? p['items'] as List<dynamic>? ?? [] : p as List<dynamic>? ?? []; roles = items.map((e) => Map<String, dynamic>.from(e as Map)).toList(); permissions = permissionItems.map((e) => Map<String, dynamic>.from(e as Map)).toList(); } finally { if (mounted) setState(() => loading = false); } }
  Future<void> edit([Map<String, dynamic>? role]) async { final payload = await showModalBottomSheet<Map<String, dynamic>>(context: context, isScrollControlled: true, builder: (_) => _RoleEditorSheet(role: role, permissions: permissions)); if (payload == null) return; try { if (role == null) { await widget.api.post('/roles', payload); } else { await widget.api.patch('/roles/${role['id']}', payload); } await load(); } on ApiException catch (e) { if (mounted) _snack(context, e.message); } }
  @override Widget build(BuildContext context) => _PlatformPage(title: 'Roles', floatingActionButton: FloatingActionButton(onPressed: () => edit(), child: const Icon(Icons.add)), child: ListView(padding: const EdgeInsets.all(14), children: [
    const _SearchVisual(hint: 'Search roles...'), const SizedBox(height: 12),
    if (loading) const Center(child: CircularProgressIndicator()) else for (var i = 0; i < roles.length; i++) ...[
      Card(child: ListTile(onTap: () => edit(roles[i]), contentPadding: const EdgeInsets.all(14), leading: Container(width: 38, height: 38, decoration: BoxDecoration(color: _roleColor(i).withValues(alpha: .12), borderRadius: BorderRadius.circular(9)), child: Icon(Icons.badge_outlined, color: _roleColor(i))), title: Text('${roles[i]['name'] ?? 'Role'}', style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text('${roles[i]['description'] ?? 'Platform access role'}\n${(roles[i]['permissions'] as List?)?.length ?? 0} permissions'), isThreeLine: true, trailing: const Icon(Icons.chevron_right))), const SizedBox(height: 8),
    ],
  ]));
}

class PlatformPermissionsScreen extends StatefulWidget {
  const PlatformPermissionsScreen({super.key, required this.api}); final ApiClient api;
  @override State<PlatformPermissionsScreen> createState() => _PlatformPermissionsScreenState();
}
class _PlatformPermissionsScreenState extends State<PlatformPermissionsScreen> {
  List<Map<String, dynamic>> permissions = []; bool loading = true;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async { try { final r = await widget.api.get('/permissions'); final items = r is Map ? r['items'] as List<dynamic>? ?? [] : r as List<dynamic>? ?? []; permissions = items.map((e) => Map<String, dynamic>.from(e as Map)).toList(); } finally { if (mounted) setState(() => loading = false); } }
  @override Widget build(BuildContext context) { final groups = <String, List<Map<String, dynamic>>>{}; for (final p in permissions) { final name = _permissionName(p); final group = titleCase(name.split(RegExp(r'[.:_]')).first); groups.putIfAbsent(group, () => []).add(p); } return _PlatformPage(title: 'Permissions', child: ListView(padding: const EdgeInsets.all(14), children: [if (loading) const Center(child: CircularProgressIndicator()) else if (permissions.isEmpty) const _EmptyCard(message: 'No permissions are available') else for (final group in groups.entries) ...[Text(group.key, style: const TextStyle(fontWeight: FontWeight.w800)), const SizedBox(height: 8), Card(child: Column(children: [for (var i = 0; i < group.value.length; i++) ...[ListTile(leading: Icon(Icons.key_outlined, color: Theme.of(context).colorScheme.primary), title: Text(titleCase(_permissionName(group.value[i])), style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: _permissionDescription(group.value[i]) == null ? null : Text(_permissionDescription(group.value[i])!), trailing: const Icon(Icons.check_circle, color: Color(0xFF15803D))), if (i < group.value.length - 1) const Divider(height: 1)]])), const SizedBox(height: 16)] ])); }
}

class PlatformAuditLogsScreen extends StatefulWidget { const PlatformAuditLogsScreen({super.key, required this.api}); final ApiClient api; @override State<PlatformAuditLogsScreen> createState() => _PlatformAuditLogsScreenState(); }
class _PlatformAuditLogsScreenState extends State<PlatformAuditLogsScreen> {
  List<Map<String, dynamic>> logs = []; bool loading = true;
  @override void initState() { super.initState(); load(); }
  Future<void> load() async { setState(() => loading = true); try { final r = await widget.api.get('/audit-logs', query: {'page': 1, 'size': 100}); final items = r is Map ? r['items'] as List<dynamic>? ?? [] : r as List<dynamic>? ?? []; logs = items.map((e) => Map<String, dynamic>.from(e as Map)).toList(); } finally { if (mounted) setState(() => loading = false); } }
  @override Widget build(BuildContext context) => _PlatformPage(title: 'Audit Logs', child: RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(14), children: [const _SearchVisual(hint: 'Search logs...'), const SizedBox(height: 14), if (loading) const Center(child: CircularProgressIndicator()) else Card(child: Column(children: [for (var i = 0; i < logs.length; i++) ...[_AuditTile(log: logs[i]), if (i < logs.length - 1) const Divider(height: 1, indent: 54)]]))])));
}

class PlatformReportsScreen extends StatefulWidget {
  const PlatformReportsScreen({super.key, required this.api});
  final ApiClient api;
  @override State<PlatformReportsScreen> createState() => _PlatformReportsScreenState();
}
class _PlatformReportsScreenState extends State<PlatformReportsScreen> {
  @override
  Widget build(BuildContext context) => _PlatformPage(
    title: 'Reports',
    child: FutureBuilder<dynamic>(
      future: widget.api.get('/platform/reports/summary'),
      builder: (context, snapshot) {
        if (snapshot.hasError) return _ErrorCard(message: '${snapshot.error}', retry: () => setState(() {}));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final data = Map<String, dynamic>.from(snapshot.data as Map);
        final hotels = _number(data['hotels']);
        final active = _number(data['active_hotels']);
        final bookings = _number(data['bookings']);
        final revenue = _number(data['revenue']);
        final users = _number(data['hotel_users']);
        final activeRate = hotels == 0 ? 0.0 : active / hotels;
        final revenuePerBooking = bookings == 0 ? 0.0 : revenue / bookings;
        final usersPerHotel = hotels == 0 ? 0.0 : users / hotels;
        return ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 40), children: [
          const Text('Performance report', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          Text('Operational health and commercial efficiency across the platform.', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Executive summary', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            _ReportInsight(label: 'Active hotel rate', value: '${(activeRate * 100).toStringAsFixed(1)}%', progress: activeRate, color: const Color(0xFF16803D)),
            _ReportInsight(label: 'Revenue per booking', value: revenuePerBooking.toStringAsFixed(2), progress: (revenuePerBooking / 500).clamp(0, 1), color: const Color(0xFF2563EB)),
            _ReportInsight(label: 'Users per hotel', value: usersPerHotel.toStringAsFixed(1), progress: (usersPerHotel / 20).clamp(0, 1), color: const Color(0xFF7C3AED)),
          ]))),
          const SizedBox(height: 12),
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Commercial trend', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('Current platform revenue and booking movement', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 18),
            SizedBox(height: 190, child: CustomPaint(painter: _PlatformChart(Theme.of(context).colorScheme.primary), size: Size.infinite)),
          ]))),
          const SizedBox(height: 12),
          Card(child: Column(children: [
            const ListTile(title: Text('Report totals', style: TextStyle(fontWeight: FontWeight.w800))),
            const Divider(height: 1),
            _ReportTotalRow('Gross revenue', compactNumber(data['revenue'])),
            _ReportTotalRow('Bookings processed', compactNumber(data['bookings'])),
            _ReportTotalRow('Hotels reporting', '$active of $hotels'),
            _ReportTotalRow('Managed hotel users', compactNumber(data['hotel_users'])),
          ])),
        ]);
      },
    ),
  );
}

class PlatformSettingsScreen extends StatelessWidget {
  const PlatformSettingsScreen({super.key});
  @override Widget build(BuildContext context) => _PlatformPage(title: 'Platform Settings', child: ListView(padding: const EdgeInsets.all(14), children: const [
    _SettingsTile(Icons.settings_outlined, 'General Settings', 'Platform name, logo, and info'),
    _SettingsTile(Icons.mail_outline, 'Email Settings', 'SMTP and email configuration'),
    _SettingsTile(Icons.language_outlined, 'Currency & Localization', 'Default currency and timezone'),
    _SettingsTile(Icons.security_outlined, 'Security', 'Password policy and sessions'),
    _SettingsTile(Icons.credit_card_outlined, 'Subscription', 'Manage platform plan'),
    _SettingsTile(Icons.backup_outlined, 'Backup & Maintenance', 'Database backups and logs'),
    _SettingsTile(Icons.api_outlined, 'API Settings', 'API keys and rate limits'),
  ]));
}

class _RoleEditorSheet extends StatefulWidget {
  const _RoleEditorSheet({required this.role, required this.permissions});
  final Map<String, dynamic>? role;
  final List<Map<String, dynamic>> permissions;
  @override State<_RoleEditorSheet> createState() => _RoleEditorSheetState();
}
class _RoleEditorSheetState extends State<_RoleEditorSheet> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController name;
  late final TextEditingController description;
  late final Set<String> selected;
  @override void initState() {
    super.initState();
    name = TextEditingController(text: widget.role?['name']?.toString() ?? '');
    description = TextEditingController(text: widget.role?['description']?.toString() ?? '');
    selected = ((widget.role?['permissions'] as List<dynamic>?) ?? const []).map((item) {
      if (item is Map) return _permissionName(Map<String, dynamic>.from(item));
      return item.toString();
    }).toSet();
  }
  @override void dispose() { name.dispose(); description.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.viewInsetsOf(context).bottom + 20),
    child: SafeArea(child: Form(key: formKey, child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [Expanded(child: Text(widget.role == null ? 'Create role' : 'Edit role', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800))), IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close))]),
      const SizedBox(height: 14),
      TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Role name'), validator: (value) => (value?.trim().length ?? 0) < 2 ? 'Enter a role name' : null),
      const SizedBox(height: 12),
      TextFormField(controller: description, decoration: const InputDecoration(labelText: 'Description'), maxLines: 2),
      const SizedBox(height: 20),
      const Text('Permissions', style: TextStyle(fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      if (widget.permissions.isEmpty) const Text('No permissions available') else Card(child: Column(children: [for (var i = 0; i < widget.permissions.length; i++) ...[
        CheckboxListTile(
          value: selected.contains(_permissionName(widget.permissions[i])),
          onChanged: (checked) => setState(() { final value = _permissionName(widget.permissions[i]); checked == true ? selected.add(value) : selected.remove(value); }),
          title: Text(titleCase(_permissionName(widget.permissions[i]))),
          subtitle: _permissionDescription(widget.permissions[i]) == null ? null : Text(_permissionDescription(widget.permissions[i])!),
          controlAffinity: ListTileControlAffinity.trailing,
        ),
        if (i < widget.permissions.length - 1) const Divider(height: 1),
      ]])),
      const SizedBox(height: 18),
      FilledButton(onPressed: () { if (!formKey.currentState!.validate()) return; Navigator.pop(context, {'name': name.text.trim(), 'description': description.text.trim(), 'permissions': selected.toList()}); }, child: Text(widget.role == null ? 'Create role' : 'Save changes')),
    ])))),
  );
}

class _PlatformPage extends StatelessWidget {
  const _PlatformPage({required this.title, required this.child, this.trailing, this.floatingActionButton}); final String title; final Widget child; final Widget? trailing; final Widget? floatingActionButton;
  @override Widget build(BuildContext context) => Scaffold(backgroundColor: const Color(0xFFF7F8F7), floatingActionButton: floatingActionButton, body: trailing == null ? child : Column(children: [Align(alignment: Alignment.centerRight, child: Padding(padding: const EdgeInsets.fromLTRB(12, 6, 12, 0), child: trailing!)), Expanded(child: child)]));
}
class _SearchBox extends StatelessWidget { const _SearchBox({required this.controller, required this.hint, required this.onChanged}); final TextEditingController controller; final String hint; final ValueChanged<String> onChanged; @override Widget build(BuildContext context) => TextField(controller: controller, onChanged: onChanged, decoration: InputDecoration(hintText: hint, prefixIcon: const Icon(Icons.search, size: 20), suffixIcon: const Icon(Icons.tune, size: 19), isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none))); }
class _SearchVisual extends StatelessWidget { const _SearchVisual({required this.hint}); final String hint; @override Widget build(BuildContext context) => TextField(decoration: InputDecoration(hintText: hint, prefixIcon: const Icon(Icons.search), isDense: true)); }
class _FilterTabs extends StatelessWidget { const _FilterTabs({required this.values, required this.selected, required this.counts, required this.onSelected}); final List<String> values; final String selected; final Map<String, int> counts; final ValueChanged<String> onSelected; @override Widget build(BuildContext context) => SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [for (final value in values) Padding(padding: const EdgeInsets.only(right: 16), child: InkWell(onTap: () => onSelected(value), child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Column(children: [Text('${titleCase(value)} (${counts[value] ?? 0})', style: TextStyle(fontWeight: selected == value ? FontWeight.w800 : FontWeight.w500, color: selected == value ? Theme.of(context).colorScheme.primary : null)), const SizedBox(height: 6), Container(height: 2, width: 38, color: selected == value ? Theme.of(context).colorScheme.primary : Colors.transparent)]))))])); }
class _HotelListCard extends StatelessWidget {
  const _HotelListCard({required this.hotel, required this.onTap});
  final Map<String, dynamic> hotel;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(borderRadius: BorderRadius.circular(9), child: SizedBox(width: 72, height: 72, child: NetworkImageView(url: hotel['public_image_url']?.toString()))),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text('${hotel['name'] ?? 'Hotel'}', style: const TextStyle(fontWeight: FontWeight.w800))),
              const SizedBox(width: 8),
              _StatusPill('${hotel['status'] ?? 'active'}'),
            ]),
            const SizedBox(height: 5),
            Text('${hotel['district'] ?? hotel['public_address'] ?? hotel['address'] ?? '-'}', maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 6),
            Text('${hotel['room_count'] ?? 0} rooms  •  ${hotel['staff_count'] ?? 0} staff', style: Theme.of(context).textTheme.bodySmall),
          ])),
        ]),
      ),
    ),
  );
}
class _StatusPill extends StatelessWidget { const _StatusPill(this.value); final String value; @override Widget build(BuildContext context) { final lower = value.toLowerCase(); final color = lower.contains('suspend') || lower.contains('inactive') ? const Color(0xFFD97706) : lower.contains('admin') ? const Color(0xFF166534) : const Color(0xFF15803D); return Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: color.withValues(alpha: .11), borderRadius: BorderRadius.circular(20)), child: Text(titleCase(value), style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700))); } }
class _MiniMetric extends StatelessWidget { const _MiniMetric({required this.label, required this.value}); final String label, value; @override Widget build(BuildContext context) => Column(children: [Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)), Text(label, style: Theme.of(context).textTheme.bodySmall)]); }
class _SegmentBar extends StatelessWidget {
  const _SegmentBar({required this.labels, required this.selected, required this.onSelected});
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(color: const Color(0xFFEEF1EE), borderRadius: BorderRadius.circular(9)),
    child: Row(children: [for (var i = 0; i < labels.length; i++) Expanded(child: InkWell(
      onTap: () => onSelected(i),
      borderRadius: BorderRadius.circular(7),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(color: i == selected ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(7)),
        child: Text(labels[i], textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: i == selected ? FontWeight.w700 : FontWeight.w500)),
      ),
    ))]),
  );
}
class _HotelStatCard extends StatelessWidget {
  const _HotelStatCard(this.label, this.value, this.icon);
  final String label;
  final dynamic value;
  final IconData icon;
  @override Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: Theme.of(context).colorScheme.primary), const Spacer(), Text('$value', maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)), Text(label, style: Theme.of(context).textTheme.bodySmall)])));
}
class _DetailLine extends StatelessWidget { const _DetailLine(this.icon, this.label, this.value); final IconData icon; final String label; final dynamic value; @override Widget build(BuildContext context) => ListTile(leading: Icon(icon, size: 20), title: Text(label, style: Theme.of(context).textTheme.bodySmall), subtitle: Text('$value'), dense: true); }
class _AuditTile extends StatelessWidget { const _AuditTile({required this.log}); final Map<String, dynamic> log; @override Widget build(BuildContext context) => ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5), leading: CircleAvatar(radius: 16, backgroundColor: Theme.of(context).colorScheme.primaryContainer, child: Icon(Icons.bolt, size: 15, color: Theme.of(context).colorScheme.primary)), title: Text(titleCase('${log['action'] ?? 'Activity'}'), style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text('${log['resource_type'] ?? '-'}\nby ${log['actor_id'] ?? 'System Administrator'}'), isThreeLine: true, trailing: Text(shortDate(log['created_at']), style: Theme.of(context).textTheme.bodySmall)); }
class _ReportCard extends StatelessWidget { const _ReportCard({required this.label, required this.value}); final String label, value; @override Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: Theme.of(context).textTheme.bodySmall), const Spacer(), Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)), Text('+12.3%', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 11))]))); }
class _ReportInsight extends StatelessWidget {
  const _ReportInsight({required this.label, required this.value, required this.progress, required this.color});
  final String label, value;
  final double progress;
  final Color color;
  @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 16), child: Column(children: [Row(children: [Expanded(child: Text(label)), Text(value, style: const TextStyle(fontWeight: FontWeight.w800))]), const SizedBox(height: 7), LinearProgressIndicator(value: progress, minHeight: 7, borderRadius: BorderRadius.circular(8), color: color, backgroundColor: color.withValues(alpha: .1))]));
}
class _ReportTotalRow extends StatelessWidget {
  const _ReportTotalRow(this.label, this.value);
  final String label, value;
  @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), child: Row(children: [Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)), Text(value, style: const TextStyle(fontWeight: FontWeight.w700))]));
}
class _PlatformChart extends CustomPainter { const _PlatformChart(this.color); final Color color; @override void paint(Canvas canvas, Size size) { final p = Path()..moveTo(0, size.height*.8)..lineTo(size.width*.18, size.height*.62)..lineTo(size.width*.34, size.height*.72)..lineTo(size.width*.5, size.height*.4)..lineTo(size.width*.68, size.height*.55)..lineTo(size.width*.84, size.height*.22)..lineTo(size.width, size.height*.08); canvas.drawPath(p, Paint()..color=color..strokeWidth=2..style=PaintingStyle.stroke); } @override bool shouldRepaint(covariant _PlatformChart old) => false; }
class _SettingsTile extends StatelessWidget { const _SettingsTile(this.icon, this.title, this.subtitle); final IconData icon; final String title, subtitle; @override Widget build(BuildContext context) => Card(child: ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), leading: Icon(icon, color: Theme.of(context).colorScheme.primary), title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text(subtitle), trailing: const Icon(Icons.chevron_right))); }
class _ErrorCard extends StatelessWidget { const _ErrorCard({required this.message, required this.retry}); final String message; final VoidCallback retry; @override Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(children: [Text(message), const SizedBox(height: 10), FilledButton(onPressed: retry, child: const Text('Try again'))]))); }
class _EmptyCard extends StatelessWidget { const _EmptyCard({required this.message}); final String message; @override Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(32), child: Center(child: Text(message)))); }
Color _roleColor(int i) => [const Color(0xFF2563EB), const Color(0xFFBE123C), const Color(0xFFD97706), const Color(0xFF15803D), const Color(0xFF7C3AED)][i % 5];
double _number(dynamic value) => double.tryParse('$value') ?? 0;
String _permissionName(Map<String, dynamic> permission) {
  final value = permission['name'] ?? permission['code'];
  return value?.toString().trim().isNotEmpty == true ? value.toString() : 'Unnamed permission';
}
String? _permissionDescription(Map<String, dynamic> permission) {
  final value = permission['description']?.toString().trim();
  return value == null || value.isEmpty || value == 'null' ? null : value;
}
String _initials(String name) => name.trim().split(RegExp(r'\s+')).take(2).map((e) => e.isEmpty ? '' : e[0].toUpperCase()).join();
void _snack(BuildContext context, String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));
