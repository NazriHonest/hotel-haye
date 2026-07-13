import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../shared/network_image_view.dart';
import 'public_booking_screen.dart';
import 'public_booking_status_screen.dart';
import 'public_hotel_details_screen.dart';
import 'public_map_search_screen.dart';

class PublicHomeScreen extends StatefulWidget {
  const PublicHomeScreen({
    super.key,
    required this.api,
    required this.onAdminLogin,
  });

  final ApiClient api;
  final VoidCallback onAdminLogin;

  @override
  State<PublicHomeScreen> createState() => _PublicHomeScreenState();
}

class _PublicHomeScreenState extends State<PublicHomeScreen> {
  final searchController = TextEditingController();
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> hotels = [];
  List<String> districts = [];

  @override
  void initState() {
    super.initState();
    loadHotels();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadHotels() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final search = searchController.text.trim();
      if (districts.isEmpty) {
        try {
          final districtsResponse = await widget.api.get('/public/districts');
          final items = districtsResponse is Map
              ? districtsResponse['items'] as List<dynamic>? ?? []
              : districtsResponse as List<dynamic>? ?? [];
          districts = items.map((item) => item.toString()).toList();
        } catch (_) {}
      }
      final response = search.isEmpty
          ? await widget.api.get('/public/hotels')
          : await widget.api.get(
              '/public/search/hotels',
              query: {'district': search},
            );
      final items = response is Map
          ? response['items'] as List<dynamic>? ?? []
          : response as List<dynamic>;
      hotels = items
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    } on ApiException catch (exception) {
      error = exception.message;
    } catch (exception) {
      error = exception.toString();
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  void openBooking(Map<String, dynamic> hotel) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(hotel['name']?.toString() ?? 'Book')),
          body: PublicBookingScreen(
            api: widget.api,
            initialSlug: hotel['slug']?.toString(),
          ),
        ),
      ),
    );
  }

  void openDetails(Map<String, dynamic> hotel) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            PublicHotelDetailsScreen(api: widget.api, hotel: hotel),
      ),
    );
  }

  void openMap() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PublicMapSearchScreen(api: widget.api),
      ),
    );
  }

  void openBookingStatus() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PublicBookingStatusScreen(api: widget.api),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7F3),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6F7F3),
        title: const Text('Discover'),
        actions: [
          IconButton(
            onPressed: openMap,
            icon: const Icon(Icons.map_outlined),
            tooltip: 'Map Search',
          ),
          IconButton(
            onPressed: openBookingStatus,
            icon: const Icon(Icons.receipt_long_outlined),
            tooltip: 'Booking Status',
          ),
          IconButton(
            onPressed: widget.onAdminLogin,
            icon: const Icon(Icons.admin_panel_settings_outlined),
            tooltip: 'Admin Login',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadHotels,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Find your next stay',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Beautiful hotels, clear details, quick room booking.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: TextField(
                          controller: searchController,
                          decoration: InputDecoration(
                            hintText: 'Search district',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: IconButton(
                              onPressed: loadHotels,
                              icon: const Icon(Icons.tune_outlined),
                              tooltip: 'Search',
                            ),
                            border: InputBorder.none,
                            filled: false,
                          ),
                          onSubmitted: (_) => loadHotels(),
                        ),
                      ),
                    ),
                    if (districts.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: districts.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) => ActionChip(
                            label: Text(districts[index]),
                            onPressed: () {
                              searchController.text = districts[index];
                              loadHotels();
                            },
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: openMap,
                            icon: const Icon(Icons.map_outlined),
                            label: const Text('Map'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: openBookingStatus,
                            icon: const Icon(Icons.receipt_long_outlined),
                            label: const Text('Status'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (loading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (error != null)
              SliverFillRemaining(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(error!, textAlign: TextAlign.center),
                  ),
                ),
              )
            else if (hotels.isEmpty)
              const SliverFillRemaining(
                child: Center(child: Text('No active hotels are available.')),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 72),
                sliver: SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _columnsFor(context),
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 18,
                    childAspectRatio: _ratioFor(context),
                  ),
                  itemCount: hotels.length,
                  itemBuilder: (context, index) => _HotelCard(
                    hotel: hotels[index],
                    onDetails: () => openDetails(hotels[index]),
                    onBook: () => openBooking(hotels[index]),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  int _columnsFor(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width >= 1000) return 4;
    if (width >= 700) return 3;
    if (width >= 430) return 2;
    return 1;
  }

  double _ratioFor(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width < 430) return 0.82;
    if (width < 700) return 0.70;
    return 0.66;
  }
}

class _HotelCard extends StatelessWidget {
  const _HotelCard({
    required this.hotel,
    required this.onDetails,
    required this.onBook,
  });

  final Map<String, dynamic> hotel;
  final VoidCallback onDetails;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final location = [
      hotel['public_address'],
      hotel['district'],
    ].where((item) => item != null && item.toString().isNotEmpty).join(', ');
    return InkWell(
      onTap: onDetails,
      borderRadius: BorderRadius.circular(8),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: NetworkImageView(
                url: hotel['public_image_url']?.toString(),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.12),
                    Colors.black.withValues(alpha: 0.08),
                    Colors.black.withValues(alpha: 0.62),
                  ],
                ),
              ),
            ),
          ),
          const Positioned(
            top: 12,
            right: 12,
            child: _CircleIcon(icon: Icons.favorite_border),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            hotel['name']?.toString() ?? 'Hotel',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            location.isEmpty
                                ? hotel['public_address']?.toString() ?? ''
                                : location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if ((hotel['currency']?.toString() ?? '').isNotEmpty)
                          _HotelBadge(value: hotel['currency'].toString()),
                        if ((hotel['available_room_count']?.toString() ?? '')
                            .isNotEmpty)
                          _HotelBadge(
                            value: '${hotel['available_room_count']} available',
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: onDetails,
                            child: const Text('Details'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton(
                            onPressed: onBook,
                            child: const Text('Book'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HotelBadge extends StatelessWidget {
  const _HotelBadge({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFF3F6F1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(value, style: Theme.of(context).textTheme.bodySmall),
      ),
    );
  }
}

class _CircleIcon extends StatelessWidget {
  const _CircleIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        shape: BoxShape.circle,
      ),
      child: Padding(
        padding: const EdgeInsets.all(9),
        child: Icon(icon, size: 19),
      ),
    );
  }
}
