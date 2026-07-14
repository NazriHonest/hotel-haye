import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../shared/formatters.dart';
import '../../shared/network_image_view.dart';
import 'public_booking_status_screen.dart';
import 'public_hotel_details_screen.dart';
import 'public_map_search_screen.dart';

const publicBlue = Color(0xFF2563B9);

class PublicHomeScreen extends StatefulWidget {
  const PublicHomeScreen({super.key, required this.api, required this.onAdminLogin});
  final ApiClient api;
  final VoidCallback onAdminLogin;
  @override State<PublicHomeScreen> createState() => _PublicHomeScreenState();
}

class _PublicHomeScreenState extends State<PublicHomeScreen> {
  final search = TextEditingController();
  List<Map<String, dynamic>> hotels = [];
  List<String> districts = [];
  String district = 'all';
  bool loading = true;
  String? error;

  @override void initState() { super.initState(); load(); }
  @override void dispose() { search.dispose(); super.dispose(); }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      if (districts.isEmpty) {
        final response = await widget.api.get('/public/districts');
        final values = response is Map ? response['items'] as List<dynamic>? ?? [] : response as List<dynamic>? ?? [];
        districts = values.map((value) => value.toString()).toList();
      }
      final query = search.text.trim();
      final response = district == 'all'
          ? await widget.api.get('/public/hotels')
          : await widget.api.get('/public/search/hotels', query: {'district': district});
      hotels = _publicItems(response);
      if (query.isNotEmpty) {
        final normalized = query.toLowerCase();
        hotels = hotels.where((hotel) => '${hotel['name']} ${hotel['district']} ${hotel['public_address']}'.toLowerCase().contains(normalized)).toList();
      }
    } on ApiException catch (e) { error = e.message; }
    catch (e) { error = '$e'; }
    finally { if (mounted) setState(() => loading = false); }
  }

  void details(Map<String, dynamic> hotel) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PublicHotelDetailsScreen(api: widget.api, hotel: hotel)));
  void map() => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PublicMapSearchScreen(api: widget.api)));
  void bookings() => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PublicBookingStatusScreen(api: widget.api)));

  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF7F9FC),
    appBar: AppBar(backgroundColor: publicBlue, foregroundColor: Colors.white, title: const Text('Find Hotels'), actions: [IconButton(onPressed: map, icon: const Icon(Icons.map_outlined))]),
    bottomNavigationBar: SafeArea(top: false, child: NavigationBar(selectedIndex: 0, onDestinationSelected: (index) { if (index == 1) FocusScope.of(context).requestFocus(FocusNode()); if (index == 2) map(); if (index == 3) bookings(); if (index == 4) widget.onAdminLogin(); }, destinations: const [
      NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
      NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
      NavigationDestination(icon: Icon(Icons.map_outlined), label: 'Map'),
      NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Bookings'),
      NavigationDestination(icon: Icon(Icons.person_outline), label: 'Account'),
    ])),
    body: RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 40), children: [
      DropdownButtonFormField<String>(initialValue: district, isExpanded: true, decoration: const InputDecoration(prefixIcon: Icon(Icons.location_on_outlined), labelText: 'Location'), items: [const DropdownMenuItem<String>(value: 'all', child: Text('All locations')), ...districts.map((value) => DropdownMenuItem<String>(value: value, child: Text(value)))], onChanged: (value) { district = value ?? 'all'; load(); }),
      const SizedBox(height: 10),
      TextField(controller: search, decoration: InputDecoration(hintText: 'Where are you going?', prefixIcon: const Icon(Icons.search), suffixIcon: IconButton(onPressed: load, icon: const Icon(Icons.tune_outlined))), onSubmitted: (_) => load()),
      const SizedBox(height: 18),
      const Text('Popular Hotels', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
      const SizedBox(height: 10),
      if (loading) const Padding(padding: EdgeInsets.all(50), child: Center(child: CircularProgressIndicator()))
      else if (error != null) _PublicMessage(message: error!, action: load)
      else if (hotels.isEmpty) const _PublicMessage(message: 'No hotels match your search')
      else for (final hotel in hotels) ...[
        _PublicHotelCard(hotel: hotel, onTap: () => details(hotel)),
        const SizedBox(height: 10),
      ],
    ])),
  );
}

class _PublicHotelCard extends StatelessWidget {
  const _PublicHotelCard({required this.hotel, required this.onTap});
  final Map<String, dynamic> hotel;
  final VoidCallback onTap;
  @override Widget build(BuildContext context) {
    final price = hotel['min_room_price'];
    return Card(color: const Color(0xFFF0F6FF), child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(12), child: Padding(padding: const EdgeInsets.all(9), child: Row(children: [
      ClipRRect(borderRadius: BorderRadius.circular(9), child: SizedBox(width: 78, height: 82, child: NetworkImageView(url: hotel['public_image_url']?.toString()))),
      const SizedBox(width: 11),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${hotel['name'] ?? 'Hotel'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
        Text('${hotel['district'] ?? hotel['public_address'] ?? '-'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 7),
        Row(children: [const Icon(Icons.star, size: 15, color: Color(0xFFF59E0B)), const SizedBox(width: 3), const Text('4.5', style: TextStyle(fontSize: 12)), const Spacer(), if (price != null) Text('From\n${hotel['currency'] ?? ''} ${compactNumber(price)}/night', textAlign: TextAlign.right, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700))]),
      ])),
      const SizedBox(width: 5),
      const Icon(Icons.chevron_right, color: publicBlue),
    ]))));
  }
}

class _PublicMessage extends StatelessWidget { const _PublicMessage({required this.message, this.action}); final String message; final VoidCallback? action; @override Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(24), child: Column(children: [Text(message, textAlign: TextAlign.center), if (action != null) ...[const SizedBox(height: 12), FilledButton(onPressed: action, child: const Text('Try again'))]]))); }
List<Map<String, dynamic>> _publicItems(dynamic response) { final items = response is Map ? response['items'] as List<dynamic>? ?? const [] : response as List<dynamic>? ?? const []; return items.map((item) => Map<String, dynamic>.from(item as Map)).toList(); }
