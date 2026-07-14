import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../shared/formatters.dart';
import '../../shared/network_image_view.dart';
import 'public_booking_screen.dart';
import 'public_home_screen.dart';

class PublicHotelDetailsScreen extends StatefulWidget {
  const PublicHotelDetailsScreen({super.key, required this.api, required this.hotel});
  final ApiClient api;
  final Map<String, dynamic> hotel;
  @override State<PublicHotelDetailsScreen> createState() => _PublicHotelDetailsScreenState();
}
class _PublicHotelDetailsScreenState extends State<PublicHotelDetailsScreen> {
  late Map<String, dynamic> hotel = widget.hotel;
  bool loading = true;
  List<Map<String, dynamic>> rooms = [];
  @override void initState() { super.initState(); load(); }
  Future<void> load() async {
    try {
      final slug = hotel['slug'];
      final responses = await Future.wait([widget.api.get('/public/hotels/$slug'), widget.api.get('/public/hotels/$slug/rooms/available', query: {'check_in': DateTime.now().toIso8601String().split('T').first, 'check_out': DateTime.now().add(const Duration(days: 1)).toIso8601String().split('T').first})]);
      hotel = Map<String, dynamic>.from(responses[0] as Map);
      rooms = (responses[1] as List<dynamic>).map((item) => Map<String, dynamic>.from(item as Map)).toList();
    } catch (_) {} finally { if (mounted) setState(() => loading = false); }
  }
  void book() => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PublicBookingScreen(api: widget.api, initialSlug: hotel['slug']?.toString())));
  @override Widget build(BuildContext context) {
    final prices = rooms.map((room) => double.tryParse('${room['price_per_night']}')).whereType<double>().toList()..sort();
    final location = [hotel['district'], hotel['public_address']].where((value) => value != null && '$value'.isNotEmpty).join(', ');
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(backgroundColor: publicBlue, foregroundColor: Colors.white, title: const Text('Hotel Details'), actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.share_outlined))]),
      bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(14, 8, 14, 14), child: FilledButton(onPressed: book, child: const Text('Check Availability')))),
      body: ListView(children: [
        SizedBox(height: 225, child: NetworkImageView(url: hotel['public_image_url']?.toString())),
        Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 30), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${hotel['name'] ?? 'Hotel'}', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          const Row(children: [Icon(Icons.star, color: Color(0xFFF59E0B), size: 18), Icon(Icons.star, color: Color(0xFFF59E0B), size: 18), Icon(Icons.star, color: Color(0xFFF59E0B), size: 18), Icon(Icons.star, color: Color(0xFFF59E0B), size: 18), Icon(Icons.star_half, color: Color(0xFFF59E0B), size: 18), SizedBox(width: 5), Text('4.5 (120 reviews)', style: TextStyle(fontSize: 12))]),
          const SizedBox(height: 8),
          Row(children: [const Icon(Icons.location_on_outlined, size: 17), const SizedBox(width: 4), Expanded(child: Text(location.isEmpty ? 'Location not provided' : location))]),
          const SizedBox(height: 18),
          const Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [_Amenity(Icons.wifi, 'Free WiFi'), _Amenity(Icons.restaurant_outlined, 'Breakfast'), _Amenity(Icons.local_parking_outlined, 'Parking'), _Amenity(Icons.ac_unit, 'AC')]),
          const SizedBox(height: 20),
          Text((hotel['public_description']?.toString() ?? '').isEmpty ? 'A comfortable hotel with excellent service and rooms available for public booking.' : hotel['public_description'].toString(), style: const TextStyle(height: 1.5)),
          const SizedBox(height: 22),
          Text('From', style: Theme.of(context).textTheme.bodySmall),
          Row(children: [Text(prices.isEmpty ? '${hotel['currency'] ?? ''} —' : '${hotel['currency'] ?? ''} ${compactNumber(prices.first)}', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)), const Text(' / night')]),
          if (loading) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator()),
        ])),
      ]),
    );
  }
}
class _Amenity extends StatelessWidget { const _Amenity(this.icon, this.label); final IconData icon; final String label; @override Widget build(BuildContext context) => Column(children: [Icon(icon, color: publicBlue), const SizedBox(height: 5), Text(label, style: const TextStyle(fontSize: 11))]); }
