import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../core/api_client.dart';
import '../../shared/network_image_view.dart';
import 'public_booking_screen.dart';
import 'public_hotel_details_screen.dart';

class PublicMapSearchScreen extends StatefulWidget {
  const PublicMapSearchScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<PublicMapSearchScreen> createState() => _PublicMapSearchScreenState();
}

class _PublicMapSearchScreenState extends State<PublicMapSearchScreen> {
  final search = TextEditingController(text: 'Mogadishu');
  final httpClient = http.Client();
  bool loading = true;
  String? error;
  double centerLat = 2.0469;
  double centerLon = 45.3182;
  int zoom = 12;
  int zoomAtScaleStart = 12;
  List<Map<String, dynamic>> hotels = [];
  Map<String, dynamic>? selectedHotel;

  @override
  void initState() {
    super.initState();
    loadHotels();
  }

  @override
  void dispose() {
    search.dispose();
    httpClient.close();
    super.dispose();
  }

  Future<void> loadHotels() async {
    setState(() {
      loading = true;
      error = null;
      selectedHotel = null;
    });
    try {
      final response = await widget.api.get('/public/hotels');
      final items = response is Map
          ? response['items'] as List<dynamic>? ?? []
          : response as List<dynamic>? ?? [];
      hotels = items
          .map((item) => Map<String, dynamic>.from(item as Map))
          .where((hotel) => _lat(hotel) != null && _lon(hotel) != null)
          .toList();
    } on ApiException catch (exception) {
      error = exception.message;
    } catch (exception) {
      error = exception.toString();
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> searchPlace() async {
    final query = search.text.trim();
    if (query.isEmpty) return;
    setState(() {
      loading = true;
      error = null;
      selectedHotel = null;
    });
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': query,
        'format': 'jsonv2',
        'limit': '1',
      });
      final response = await httpClient.get(
        uri,
        headers: const {'user-agent': 'HotelHayeFlutter/1.0'},
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(response.statusCode, 'Map search failed');
      }
      final items = jsonDecode(response.body) as List<dynamic>;
      if (items.isEmpty) throw ApiException(404, 'Place not found');
      final first = Map<String, dynamic>.from(items.first as Map);
      centerLat = double.parse(first['lat'].toString());
      centerLon = double.parse(first['lon'].toString());
      await loadHotels();
    } on ApiException catch (exception) {
      error = exception.message;
    } catch (exception) {
      error = exception.toString();
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  List<Map<String, dynamic>> get sortedHotels {
    final copy = [...hotels];
    copy.sort((a, b) {
      final da = _distanceKm(centerLat, centerLon, _lat(a)!, _lon(a)!);
      final db = _distanceKm(centerLat, centerLon, _lat(b)!, _lon(b)!);
      return da.compareTo(db);
    });
    return copy;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2563B9),
        foregroundColor: Colors.white,
        title: const Text('Hotels on map'),
        actions: [
          IconButton(
            onPressed: loading ? null : loadHotels,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh hotels',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: search,
                    decoration: const InputDecoration(
                      hintText: 'Search place or district',
                      prefixIcon: Icon(Icons.map_outlined),
                    ),
                    onSubmitted: (_) => searchPlace(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: loading ? null : searchPlace,
                  icon: const Icon(Icons.search),
                  tooltip: 'Search map',
                ),
              ],
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(error!, textAlign: TextAlign.center),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final selected = selectedHotel;
                      return GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onScaleStart: (_) => zoomAtScaleStart = zoom,
                        onScaleUpdate: (details) {
                          final delta = details.pointerCount >= 2
                              ? (math.log(details.scale) / math.ln2).round()
                              : 0;
                          final nextZoom = (zoomAtScaleStart + delta).clamp(2, 17).toInt();
                          final projected = _project(centerLat, centerLon, nextZoom);
                          final nextCenter = _unproject(
                            projected.dx - details.focalPointDelta.dx,
                            projected.dy - details.focalPointDelta.dy,
                            nextZoom,
                          );
                          setState(() {
                            zoom = nextZoom;
                            centerLat = nextCenter.dx;
                            centerLon = nextCenter.dy;
                            selectedHotel = null;
                          });
                        },
                        child: Stack(
                          children: [
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.translucent,
                              onTap: () =>
                                  setState(() => selectedHotel = null),
                              child: _OsmTiles(
                                centerLat: centerLat,
                                centerLon: centerLon,
                                zoom: zoom,
                                width: constraints.maxWidth,
                                height: constraints.maxHeight,
                              ),
                            ),
                          ),
                          for (final hotel in hotels)
                            _HotelMarker(
                              hotel: hotel,
                              centerLat: centerLat,
                              centerLon: centerLon,
                              zoom: zoom,
                              width: constraints.maxWidth,
                              height: constraints.maxHeight,
                              selected: identical(hotel, selected),
                              onTap: () =>
                                  setState(() => selectedHotel = hotel),
                            ),
                          if (selected != null)
                            _PinnedHotelCard(
                              hotel: selected,
                              centerLat: centerLat,
                              centerLon: centerLon,
                              zoom: zoom,
                              width: constraints.maxWidth,
                              height: constraints.maxHeight,
                              distanceKm: _distanceKm(
                                centerLat,
                                centerLon,
                                _lat(selected)!,
                                _lon(selected)!,
                              ),
                              onClose: () =>
                                  setState(() => selectedHotel = null),
                              onDetails: () => _openDetails(selected),
                              onBook: () => _openBooking(selected),
                            ),
                          Positioned(
                            right: 12,
                            top: 12,
                            child: Column(
                              children: [
                                _MapButton(
                                  icon: Icons.add,
                                  onTap: () => setState(
                                    () =>
                                        zoom = (zoom + 1).clamp(2, 17).toInt(),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                _MapButton(
                                  icon: Icons.remove,
                                  onTap: () => setState(
                                    () =>
                                        zoom = (zoom - 1).clamp(2, 18).toInt(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 16),
            child: SizedBox(
              height: 190,
              child: sortedHotels.isEmpty
                ? const Center(child: Text('No hotels with map coordinates.'))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: sortedHotels.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final hotel = sortedHotels[index];
                      return _MapHotelCard(
                        hotel: hotel,
                        distanceKm: _distanceKm(
                          centerLat,
                          centerLon,
                          _lat(hotel)!,
                          _lon(hotel)!,
                        ),
                        onDetails: () => _openDetails(hotel),
                        onBook: () => _openBooking(hotel),
                      );
                    },
                  ),
            ),
          ),
        ],
      ),
    );
  }

  void _openDetails(Map<String, dynamic> hotel) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PublicHotelDetailsScreen(api: widget.api, hotel: hotel),
      ),
    );
  }

  void _openBooking(Map<String, dynamic> hotel) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PublicBookingScreen(
          api: widget.api,
          initialSlug: hotel['slug']?.toString(),
        ),
      ),
    );
  }
}

class _OsmTiles extends StatelessWidget {
  const _OsmTiles({
    required this.centerLat,
    required this.centerLon,
    required this.zoom,
    required this.width,
    required this.height,
  });

  final double centerLat;
  final double centerLon;
  final int zoom;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final center = _project(centerLat, centerLon, zoom);
    final centerTileX = center.dx / 256;
    final centerTileY = center.dy / 256;
    final startX = (center.dx - width / 2) / 256;
    final startY = (center.dy - height / 2) / 256;
    final firstX = startX.floor() - 1;
    final firstY = startY.floor() - 1;
    final cols = (width / 256).ceil() + 3;
    final rows = (height / 256).ceil() + 3;
    final maxTile = 1 << zoom;

    return ColoredBox(
      color: const Color(0xFFE5E7EB),
      child: Stack(
        children: [
          for (var x = firstX; x < firstX + cols; x++)
            for (var y = firstY; y < firstY + rows; y++)
              Positioned(
                left: width / 2 + (x - centerTileX) * 256,
                top: height / 2 + (y - centerTileY) * 256,
                width: 256,
                height: 256,
                child: ColoredBox(
                  color: const Color(0xFFDDE3E8),
                  child: Image.network(
                    'https://tile.openstreetmap.org/${zoom}/${x.mod(maxTile)}/${y.clamp(0, maxTile - 1)}.png',
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFD1D5DB)),
                    loadingBuilder: (context, child, progress) => progress == null ? child : const ColoredBox(color: Color(0xFFDDE3E8)),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _HotelMarker extends StatelessWidget {
  const _HotelMarker({
    required this.hotel,
    required this.centerLat,
    required this.centerLon,
    required this.zoom,
    required this.width,
    required this.height,
    required this.selected,
    required this.onTap,
  });

  final Map<String, dynamic> hotel;
  final double centerLat;
  final double centerLon;
  final int zoom;
  final double width;
  final double height;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final center = _project(centerLat, centerLon, zoom);
    final point = _project(_lat(hotel)!, _lon(hotel)!, zoom);
    final left = width / 2 + point.dx - center.dx - 18;
    final top = height / 2 + point.dy - center.dy - 42;
    if (left < -40 || top < -60 || left > width + 40 || top > height + 40) {
      return const SizedBox.shrink();
    }
    return Positioned(
      left: left,
      top: top,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Icon(
          Icons.location_on,
          size: selected ? 48 : 42,
          color: selected ? const Color(0xFFB91C1C) : const Color(0xFFDC2626),
        ),
      ),
    );
  }
}

class _PinnedHotelCard extends StatelessWidget {
  const _PinnedHotelCard({
    required this.hotel,
    required this.centerLat,
    required this.centerLon,
    required this.zoom,
    required this.width,
    required this.height,
    required this.distanceKm,
    required this.onClose,
    required this.onDetails,
    required this.onBook,
  });

  final Map<String, dynamic> hotel;
  final double centerLat;
  final double centerLon;
  final int zoom;
  final double width;
  final double height;
  final double distanceKm;
  final VoidCallback onClose;
  final VoidCallback onDetails;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    const cardHeight = 164.0;
    final cardWidth = math.min(320.0, math.max(180.0, width - 24));
    final center = _project(centerLat, centerLon, zoom);
    final point = _project(_lat(hotel)!, _lon(hotel)!, zoom);
    final markerX = width / 2 + point.dx - center.dx;
    final markerY = height / 2 + point.dy - center.dy;
    final maxLeft = math.max(12.0, width - cardWidth - 12);
    final maxTop = math.max(12.0, height - cardHeight - 12);
    final left = (markerX - cardWidth / 2).clamp(12.0, maxLeft).toDouble();
    final top = (markerY - cardHeight - 52).clamp(12.0, maxTop).toDouble();
    final arrowLeft = (markerX - left - 8)
        .clamp(18.0, cardWidth - 26)
        .toDouble();

    if (markerX < -60 ||
        markerY < -80 ||
        markerX > width + 60 ||
        markerY > height + 60) {
      return const SizedBox.shrink();
    }

    return Positioned(
      left: left,
      top: top,
      width: cardWidth,
      height: cardHeight + 8,
      child: Material(
        color: Colors.transparent,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            _MapHotelCard(
              hotel: hotel,
              distanceKm: distanceKm,
              compact: true,
              onClose: onClose,
              onDetails: onDetails,
              onBook: onBook,
            ),
            Positioned(
              left: arrowLeft,
              bottom: -7,
              child: Transform.rotate(
                angle: math.pi / 4,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x26000000),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapHotelCard extends StatelessWidget {
  const _MapHotelCard({
    required this.hotel,
    required this.distanceKm,
    required this.onDetails,
    required this.onBook,
    this.compact = false,
    this.onClose,
  });

  final Map<String, dynamic> hotel;
  final double distanceKm;
  final VoidCallback onDetails;
  final VoidCallback onBook;
  final bool compact;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: compact ? double.infinity : 300,
      height: compact ? 164 : null,
      child: Card(
        elevation: compact ? 8 : null,
        child: Padding(
          padding: EdgeInsets.fromLTRB(10, 8, onClose == null ? 10 : 4, 8),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 82,
                  height: compact ? 124 : 112,
                  child: NetworkImageView(
                    url: hotel['public_image_url']?.toString(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            hotel['name']?.toString() ?? 'Hotel',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (onClose != null)
                          SizedBox(
                            width: 26,
                            height: 26,
                            child: IconButton(
                              onPressed: onClose,
                              padding: EdgeInsets.zero,
                              tooltip: 'Close',
                              icon: const Icon(Icons.close, size: 18),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${distanceKm.toStringAsFixed(1)} km away',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      _hotelArea(hotel),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 36,
                            child: OutlinedButton(
                              onPressed: onDetails,
                              child: const Text('Detail'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: SizedBox(
                            height: 36,
                            child: FilledButton(
                              onPressed: onBook,
                              child: const Text('Book'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: IconButton(onPressed: onTap, icon: Icon(icon)),
    );
  }
}

double? _lat(Map<String, dynamic> hotel) =>
    double.tryParse(hotel['latitude']?.toString() ?? '');

double? _lon(Map<String, dynamic> hotel) =>
    double.tryParse(hotel['longitude']?.toString() ?? '');

String _hotelArea(Map<String, dynamic> hotel) {
  for (final key in ['area', 'district', 'city', 'address']) {
    final value = hotel[key]?.toString().trim();
    if (value != null && value.isNotEmpty) return value;
  }
  return 'Area unavailable';
}

Offset _project(double lat, double lon, int zoom) {
  final sinLat = math.sin(lat * math.pi / 180);
  final scale = 256.0 * (1 << zoom);
  final x = (lon + 180) / 360 * scale;
  final y =
      (0.5 - math.log((1 + sinLat) / (1 - sinLat)) / (4 * math.pi)) * scale;
  return Offset(x, y);
}

/// Returns latitude in [dx] and longitude in [dy] for a Web Mercator point.
Offset _unproject(double x, double y, int zoom) {
  final scale = 256.0 * (1 << zoom);
  final lon = x / scale * 360 - 180;
  final mercator = math.pi * (1 - 2 * y / scale);
  final sinhMercator = (math.exp(mercator) - math.exp(-mercator)) / 2;
  final lat = math.atan(sinhMercator) * 180 / math.pi;
  return Offset(lat.clamp(-85.0511, 85.0511), ((lon + 180) % 360 + 360) % 360 - 180);
}

double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
  const radius = 6371.0;
  final dLat = _rad(lat2 - lat1);
  final dLon = _rad(lon2 - lon1);
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_rad(lat1)) *
          math.cos(_rad(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  return radius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

double _rad(double value) => value * math.pi / 180;

extension on int {
  int mod(int other) => ((this % other) + other) % other;
}
