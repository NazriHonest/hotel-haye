import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../shared/formatters.dart';
import '../resources/resource_config.dart';
import '../resources/resource_screen.dart';

const _hotelGreen = Color(0xFF075E3B);

class HotelDashboardScreen extends StatefulWidget {
  const HotelDashboardScreen({super.key, required this.api});
  final ApiClient api;
  @override State<HotelDashboardScreen> createState() => _HotelDashboardScreenState();
}

class _HotelDashboardScreenState extends State<HotelDashboardScreen> {
  Map<String, dynamic> report = {};
  List<Map<String, dynamic>> bookings = [];
  bool loading = true;
  String? error;

  @override void initState() { super.initState(); load(); }
  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final results = await Future.wait([widget.api.get('/reports/dashboard'), widget.api.get('/bookings', query: {'page': 1, 'size': 5})]);
      report = Map<String, dynamic>.from(results[0] as Map);
      bookings = _items(results[1]);
    } on ApiException catch (e) { error = e.message; }
    finally { if (mounted) setState(() => loading = false); }
  }

  @override Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) return _ErrorState(error!, load);
    final metrics = [
      ('Active bookings', report['active_bookings'], Icons.event_available_outlined),
      ('Available rooms', report['available_rooms'], Icons.bed_outlined),
      ('Total rooms', report['rooms'], Icons.meeting_room_outlined),
      ('Guests', report['customers'], Icons.groups_outlined),
      ('Revenue', report['revenue'], Icons.payments_outlined),
      ('Expenses', report['expenses'], Icons.receipt_long_outlined),
    ];
    return RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.fromLTRB(14, 14, 14, 36), children: [
      const Text('Good morning,', style: TextStyle(fontSize: 17)),
      const Text('Hotel Administrator', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 23)),
      Text("Here's your hotel overview", style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 18),
      GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 2, childAspectRatio: 1.35, crossAxisSpacing: 9, mainAxisSpacing: 9, children: [for (final metric in metrics) _DashboardMetric(metric.$1, _display(metric.$2), metric.$3)]),
      const SizedBox(height: 18),
      Row(children: [const Expanded(child: Text('Recent bookings', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17))), Text('${bookings.length} latest', style: TextStyle(color: Theme.of(context).colorScheme.primary))]),
      const SizedBox(height: 9),
      Card(child: bookings.isEmpty ? const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No recent bookings'))) : Column(children: [for (var i = 0; i < bookings.length; i++) ...[_BookingTile(booking: bookings[i], onTap: () => _openBooking(context, widget.api, bookings[i])), if (i < bookings.length - 1) const Divider(height: 1)]])),
    ]));
  }
}

class HotelBookingsScreen extends StatefulWidget {
  const HotelBookingsScreen({super.key, required this.api, this.readOnly = false});
  final ApiClient api;
  final bool readOnly;
  @override State<HotelBookingsScreen> createState() => _HotelBookingsScreenState();
}
class _HotelBookingsScreenState extends State<HotelBookingsScreen> {
  final search = TextEditingController();
  List<Map<String, dynamic>> bookings = [];
  bool loading = true;
  String filter = 'all';
  @override void initState() { super.initState(); load(); }
  @override void dispose() { search.dispose(); super.dispose(); }
  Future<void> load() async { setState(() => loading = true); try { bookings = _items(await widget.api.get('/bookings', query: {'page': 1, 'size': 100})); } finally { if (mounted) setState(() => loading = false); } }
  List<Map<String, dynamic>> get visible => bookings.where((booking) {
    final customer = booking['customer'] is Map ? booking['customer'] as Map : const {};
    final text = '${booking['booking_reference']} ${customer['full_name']} ${customer['phone']}'.toLowerCase();
    return (filter == 'all' || booking['status'] == filter) && text.contains(search.text.trim().toLowerCase());
  }).toList();
  Future<void> create() async { final payload = await showModalBottomSheet<Map<String, dynamic>>(context: context, isScrollControlled: true, builder: (_) => ResourceForm(api: widget.api, config: hotelResources[2], row: null)); if (payload != null) { await widget.api.post('/bookings', payload); await load(); } }
  @override Widget build(BuildContext context) => Scaffold(backgroundColor: const Color(0xFFF4F7F5), floatingActionButton: widget.readOnly ? null : FloatingActionButton(onPressed: create, child: const Icon(Icons.add)), body: RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 80), children: [
    TextField(controller: search, onChanged: (_) => setState(() {}), decoration: const InputDecoration(hintText: 'Search bookings...', prefixIcon: Icon(Icons.search), suffixIcon: Icon(Icons.tune))),
    const SizedBox(height: 10),
    _HotelTabs(values: const ['all', 'pending', 'confirmed', 'checked_in'], selected: filter, onSelected: (value) => setState(() => filter = value)),
    const SizedBox(height: 10),
    if (loading) const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator())) else if (visible.isEmpty) const _EmptyState('No bookings found') else for (final booking in visible) ...[
      Card(child: _BookingTile(booking: booking, onTap: () async { await _openBooking(context, widget.api, booking, readOnly: widget.readOnly); load(); })),
      const SizedBox(height: 8),
    ],
  ])));
}

class HotelBookingDetailsScreen extends StatefulWidget {
  const HotelBookingDetailsScreen({super.key, required this.api, required this.booking, this.readOnly = false});
  final ApiClient api;
  final Map<String, dynamic> booking;
  final bool readOnly;
  @override State<HotelBookingDetailsScreen> createState() => _HotelBookingDetailsScreenState();
}
class _HotelBookingDetailsScreenState extends State<HotelBookingDetailsScreen> {
  late Map<String, dynamic> booking = widget.booking;
  bool loading = false;
  Future<void> refresh() async { final value = await widget.api.get('/bookings/${booking['id']}'); if (value is Map && mounted) setState(() => booking = Map<String, dynamic>.from(value)); }
  Future<void> action(String path) async { setState(() => loading = true); try { await widget.api.post('/bookings/${booking['id']}/$path', const {}); await refresh(); } on ApiException catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message))); } finally { if (mounted) setState(() => loading = false); } }
  @override Widget build(BuildContext context) {
    final customer = booking['customer'] is Map ? booking['customer'] as Map : const {};
    final room = booking['room'] is Map ? booking['room'] as Map : const {};
    final status = '${booking['status'] ?? 'pending'}';
    return Scaffold(backgroundColor: const Color(0xFFF4F7F5), appBar: AppBar(title: Text('${booking['booking_reference'] ?? 'Booking details'}')), body: ListView(padding: const EdgeInsets.all(14), children: [
      Row(children: [Expanded(child: Text('${customer['full_name'] ?? 'Guest'}', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800))), _StatusBadge(status)]),
      Text('${customer['phone'] ?? '-'}'), Text('${customer['email'] ?? '-'}'),
      const SizedBox(height: 14),
      Card(child: Column(children: [_InfoRow('Check-in', shortDate(booking['check_in_date'])), _InfoRow('Check-out', shortDate(booking['check_out_date'])), _InfoRow('Room', '${room['room_number'] ?? '-'} • ${room['room_type'] ?? 'Room'}'), _InfoRow('Guests', '${booking['number_of_guests'] ?? 1}'), _InfoRow('Total amount', _display(booking['total_amount'])), _InfoRow('Paid', _display(booking['paid_amount'])), _InfoRow('Balance', _display(booking['balance']))])),
      if (!widget.readOnly) ...[
        const SizedBox(height: 16),
        if (status == 'pending') FilledButton(onPressed: loading ? null : () => action('confirm'), child: const Text('Confirm booking')),
        if (status == 'confirmed') FilledButton(onPressed: loading ? null : () => action('check-in'), child: const Text('Check in guest')),
        if (status == 'checked_in') FilledButton(onPressed: loading ? null : () => action('check-out'), child: const Text('Check out guest')),
        if (!['cancelled', 'checked_out'].contains(status)) ...[const SizedBox(height: 9), OutlinedButton(onPressed: loading ? null : () => action('cancel'), style: OutlinedButton.styleFrom(foregroundColor: Colors.red), child: const Text('Cancel booking'))],
      ],
    ]));
  }
}

class HotelRoomsScreen extends StatefulWidget {
  const HotelRoomsScreen({super.key, required this.api, this.readOnly = false});
  final ApiClient api;
  final bool readOnly;
  @override State<HotelRoomsScreen> createState() => _HotelRoomsScreenState();
}
class _HotelRoomsScreenState extends State<HotelRoomsScreen> {
  final search = TextEditingController(); List<Map<String, dynamic>> rooms = []; bool loading = true; String filter = 'all';
  @override void initState() { super.initState(); load(); } @override void dispose() { search.dispose(); super.dispose(); }
  Future<void> load() async { setState(() => loading = true); try { rooms = _items(await widget.api.get('/rooms', query: {'page': 1, 'size': 100})); } finally { if (mounted) setState(() => loading = false); } }
  List<Map<String, dynamic>> get visible => rooms.where((r) => (filter == 'all' || r['status'] == filter) && '${r['room_number']} ${r['room_type']}'.toLowerCase().contains(search.text.toLowerCase())).toList();
  Future<void> edit([Map<String, dynamic>? room]) async { final payload = await showModalBottomSheet<Map<String, dynamic>>(context: context, isScrollControlled: true, builder: (_) => ResourceForm(api: widget.api, config: hotelResources[0], row: room)); if (payload == null) return; room == null ? await widget.api.post('/rooms', payload) : await widget.api.patch('/rooms/${room['id']}', payload); await load(); }
  @override Widget build(BuildContext context) => Scaffold(backgroundColor: const Color(0xFFF4F7F5), floatingActionButton: widget.readOnly ? null : FloatingActionButton(onPressed: () => edit(), child: const Icon(Icons.add)), body: RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 80), children: [
    TextField(controller: search, onChanged: (_) => setState(() {}), decoration: const InputDecoration(hintText: 'Search rooms...', prefixIcon: Icon(Icons.search), suffixIcon: Icon(Icons.tune))), const SizedBox(height: 10),
    _HotelTabs(values: const ['all', 'available', 'occupied', 'maintenance'], selected: filter, onSelected: (v) => setState(() => filter = v)), const SizedBox(height: 10),
    if (loading) const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator())) else if (visible.isEmpty) const _EmptyState('No rooms found') else Card(child: Column(children: [for (var i = 0; i < visible.length; i++) ...[
      ListTile(onTap: widget.readOnly ? null : () => edit(visible[i]), contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), title: Text('${visible[i]['room_number'] ?? '-'}', style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Text('${titleCase('${visible[i]['room_type'] ?? 'Room'}')}\n${_display(visible[i]['price_per_night'])} / night'), isThreeLine: true, trailing: _StatusBadge('${visible[i]['status'] ?? 'available'}')),
      if (i < visible.length - 1) const Divider(height: 1),
    ]]))
  ])));
}

class HotelGuestsScreen extends StatelessWidget {
  const HotelGuestsScreen({super.key, required this.api, this.readOnly = false});
  final ApiClient api; final bool readOnly;
  @override Widget build(BuildContext context) => ResourceScreen(api: api, config: readOnly ? _readOnly(hotelResources[1]) : hotelResources[1]);
}

class _DashboardMetric extends StatelessWidget { const _DashboardMetric(this.label, this.value, this.icon); final String label, value; final IconData icon; @override Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, size: 20, color: _hotelGreen), const Spacer(), Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)), Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall)]))); }
class _BookingTile extends StatelessWidget { const _BookingTile({required this.booking, required this.onTap}); final Map<String, dynamic> booking; final VoidCallback onTap; @override Widget build(BuildContext context) { final customer = booking['customer'] is Map ? booking['customer'] as Map : const {}; final room = booking['room'] is Map ? booking['room'] as Map : const {}; return ListTile(onTap: onTap, contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7), title: Row(children: [Expanded(child: Text('${booking['booking_reference'] ?? 'Booking'}', style: const TextStyle(fontWeight: FontWeight.w800))), _StatusBadge('${booking['status'] ?? 'pending'}')]), subtitle: Text('${customer['full_name'] ?? 'Guest'}\n${room['room_number'] ?? 'Room'} • ${shortDate(booking['check_in_date'])} – ${shortDate(booking['check_out_date'])}'), isThreeLine: true); } }
class _HotelTabs extends StatelessWidget { const _HotelTabs({required this.values, required this.selected, required this.onSelected}); final List<String> values; final String selected; final ValueChanged<String> onSelected; @override Widget build(BuildContext context) => SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [for (final value in values) Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(titleCase(value)), selected: selected == value, onSelected: (_) => onSelected(value)))])); }
class _StatusBadge extends StatelessWidget { const _StatusBadge(this.value); final String value; @override Widget build(BuildContext context) { final color = value == 'available' || value == 'confirmed' || value == 'checked_in' ? const Color(0xFF15803D) : value == 'cancelled' || value == 'occupied' ? const Color(0xFFDC2626) : const Color(0xFFD97706); return Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: color.withValues(alpha: .1), borderRadius: BorderRadius.circular(20)), child: Text(titleCase(value), style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700))); } }
class _InfoRow extends StatelessWidget { const _InfoRow(this.label, this.value); final String label, value; @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Text(label, style: Theme.of(context).textTheme.bodySmall)), Expanded(child: Text(value, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700)))])); }
class _EmptyState extends StatelessWidget { const _EmptyState(this.message); final String message; @override Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(28), child: Center(child: Text(message)))); }
class _ErrorState extends StatelessWidget { const _ErrorState(this.message, this.retry); final String message; final VoidCallback retry; @override Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(message, textAlign: TextAlign.center), const SizedBox(height: 12), FilledButton(onPressed: retry, child: const Text('Try again'))]))); }

List<Map<String, dynamic>> _items(dynamic response) { final values = response is Map ? response['items'] as List<dynamic>? ?? const [] : response as List<dynamic>? ?? const []; return values.map((item) => Map<String, dynamic>.from(item as Map)).toList(); }
String _display(dynamic value) => value is num ? compactNumber(value) : value?.toString() ?? '-';
ResourceConfig _readOnly(ResourceConfig config) => config.copyWith(actions: const [], canCreate: false, canEdit: false, canDelete: false);
Future<void> _openBooking(BuildContext context, ApiClient api, Map<String, dynamic> booking, {bool readOnly = false}) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => HotelBookingDetailsScreen(api: api, booking: booking, readOnly: readOnly)));
