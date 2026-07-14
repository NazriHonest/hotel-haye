import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../shared/formatters.dart';
import '../../shared/network_image_view.dart';
import 'public_booking_status_screen.dart';

class PublicBookingScreen extends StatefulWidget {
  const PublicBookingScreen({super.key, required this.api, this.initialSlug});

  final ApiClient api;
  final String? initialSlug;

  @override
  State<PublicBookingScreen> createState() => _PublicBookingScreenState();
}

class _PublicBookingScreenState extends State<PublicBookingScreen> {
  final slug = TextEditingController();
  final fullName = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final guests = TextEditingController(text: '1');
  final notes = TextEditingController();

  DateTime checkInDate = DateTime.now();
  DateTime checkOutDate = DateTime.now().add(const Duration(days: 1));
  bool loading = false;
  int currentStep = 0;
  String? selectedRoomId;
  Map<String, dynamic>? hotel;
  Map<String, dynamic>? confirmation;
  List<Map<String, dynamic>> rooms = [];

  @override
  void initState() {
    super.initState();
    slug.text = widget.initialSlug ?? '';
    if (slug.text.isNotEmpty) loadAvailability();
  }

  @override
  void dispose() {
    slug.dispose();
    fullName.dispose();
    phone.dispose();
    email.dispose();
    guests.dispose();
    notes.dispose();
    super.dispose();
  }

  String get checkIn => checkInDate.toIso8601String().split('T').first;
  String get checkOut => checkOutDate.toIso8601String().split('T').first;
  int get nightCount =>
      checkOutDate.difference(checkInDate).inDays.clamp(1, 365).toInt();
  int get guestCount =>
      (int.tryParse(guests.text.trim()) ?? 1).clamp(1, 50).toInt();

  Map<String, dynamic>? get selectedRoom {
    for (final room in rooms) {
      if (room['id']?.toString() == selectedRoomId) return room;
    }
    return null;
  }

  double get totalAmount {
    final price =
        double.tryParse(selectedRoom?['price_per_night']?.toString() ?? '') ??
        0;
    return price * nightCount;
  }

  void showNotice(String text, {bool isError = false}) {
    if (!mounted) return;
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? scheme.error : null,
        ),
      );
  }

  Future<void> pickDate({required bool isCheckIn}) async {
    final firstDate = isCheckIn
        ? DateTime.now()
        : checkInDate.add(const Duration(days: 1));
    final current = isCheckIn ? checkInDate : checkOutDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isBefore(firstDate) ? firstDate : current,
      firstDate: DateTime(firstDate.year, firstDate.month, firstDate.day),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (picked == null) return;
    setState(() {
      confirmation = null;
      selectedRoomId = null;
      if (isCheckIn) {
        checkInDate = picked;
        if (!checkOutDate.isAfter(checkInDate)) {
          checkOutDate = checkInDate.add(const Duration(days: 1));
        }
      } else {
        checkOutDate = picked;
      }
    });
    await loadAvailability();
  }

  Future<void> loadAvailability() async {
    if (slug.text.trim().isEmpty) {
      showNotice('Enter a hotel slug first.', isError: true);
      return;
    }
    setState(() {
      loading = true;
      confirmation = null;
      selectedRoomId = null;
    });
    try {
      final hotelResponse =
          await widget.api.get('/public/hotels/${slug.text.trim()}') as Map;
      final roomsResponse =
          await widget.api.get(
                '/public/hotels/${slug.text.trim()}/rooms/available',
                query: {'check_in': checkIn, 'check_out': checkOut},
              )
              as List;
      hotel = Map<String, dynamic>.from(hotelResponse);
      rooms = roomsResponse
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      currentStep = 0;
    } on ApiException catch (exception) {
      showNotice(exception.message, isError: true);
    } catch (exception) {
      showNotice(exception.toString(), isError: true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void continueToDetails() {
    if (selectedRoomId == null) {
      showNotice('Choose an available room first.', isError: true);
      return;
    }
    setState(() => currentStep = 1);
  }

  void continueToReview() {
    if (fullName.text.trim().isEmpty || phone.text.trim().isEmpty) {
      showNotice('Full name and phone are required.', isError: true);
      return;
    }
    setState(() => currentStep = 2);
  }

  Future<void> submitBooking() async {
    if (selectedRoomId == null) {
      showNotice('Choose an available room first.', isError: true);
      return;
    }
    if (fullName.text.trim().isEmpty || phone.text.trim().isEmpty) {
      showNotice('Full name and phone are required.', isError: true);
      return;
    }
    setState(() => loading = true);
    try {
      final response =
          await widget.api.post('/public/hotels/${slug.text.trim()}/bookings', {
                'room_id': selectedRoomId,
                'full_name': fullName.text.trim(),
                'phone': phone.text.trim(),
                if (email.text.trim().isNotEmpty) 'email': email.text.trim(),
                'check_in_date': checkIn,
                'check_out_date': checkOut,
                'number_of_guests': guestCount,
                if (notes.text.trim().isNotEmpty) 'notes': notes.text.trim(),
              })
              as Map;
      confirmation = Map<String, dynamic>.from(response);
      currentStep = 2;
      showNotice('Booking request sent successfully.');
    } on ApiException catch (exception) {
      showNotice(exception.message, isError: true);
    } catch (exception) {
      showNotice(exception.toString(), isError: true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2563B9),
        foregroundColor: Colors.white,
        title: Text(confirmation != null ? 'Booking Confirmed' : currentStep == 0 ? 'Select Dates & Room' : currentStep == 1 ? 'Guest Details' : 'Review & Confirm'),
      ),
      body: SafeArea(
        minimum: const EdgeInsets.only(bottom: 20),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (confirmation != null)
              _confirmationStep()
            else ...[
              _StepHeader(currentStep: currentStep),
              const SizedBox(height: 14),
              if (currentStep == 0) _availabilityStep(scheme),
              if (currentStep == 1) _detailsStep(),
              if (currentStep == 2) _reviewStep(scheme),
            ],
          ],
        ),
      ),
    );
  }

  Widget _availabilityStep(ColorScheme scheme) {
    return _StepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            icon: Icons.search,
            title: 'Choose stay dates',
            subtitle: '$nightCount night${nightCount == 1 ? '' : 's'} selected',
          ),
          const SizedBox(height: 12),
          if (widget.initialSlug == null) ...[
            TextField(controller: slug, decoration: InputDecoration(labelText: 'Hotel slug', prefixIcon: const Icon(Icons.business_outlined), suffixIcon: IconButton(onPressed: loading ? null : loadAvailability, icon: const Icon(Icons.search))), onSubmitted: (_) => loadAvailability()),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: _DateTile(
                  label: 'Check in',
                  value: shortDate(checkIn),
                  onTap: () => pickDate(isCheckIn: true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DateTile(
                  label: 'Check out',
                  value: shortDate(checkOut),
                  onTap: () => pickDate(isCheckIn: false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: loading ? null : loadAvailability,
            icon: loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.meeting_room_outlined),
            label: const Text('Show Available Rooms'),
          ),
          const SizedBox(height: 22),
          _SectionHeader(
            icon: Icons.king_bed_outlined,
            title: 'Available rooms',
            subtitle: rooms.isEmpty
                ? 'Rooms for your stay will appear here'
                : '${rooms.length} room${rooms.length == 1 ? '' : 's'} found',
          ),
          const SizedBox(height: 10),
          if (rooms.isEmpty)
            _EmptyState(
              loading: loading,
              text: loading ? 'Checking rooms...' : 'No rooms are available.',
            )
          else
            for (final room in rooms) ...[
              _RoomOption(
                room: room,
                nights: nightCount,
                selected: selectedRoomId == room['id']?.toString(),
                onTap: () => setState(() {
                  final roomId = room['id']?.toString();
                  selectedRoomId = selectedRoomId == roomId ? null : roomId;
                  confirmation = null;
                }),
              ),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: loading ? null : continueToDetails,
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Continue'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailsStep() {
    return _StepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            icon: Icons.assignment_outlined,
            title: 'Guest details',
            subtitle: 'Enter the information needed for the booking',
          ),
          const SizedBox(height: 14),
          _Input(controller: fullName, label: 'Full name', icon: Icons.person),
          const SizedBox(height: 12),
          _Input(controller: phone, label: 'Phone', icon: Icons.phone),
          const SizedBox(height: 12),
          _Input(
            controller: email,
            label: 'Email (optional)',
            icon: Icons.email,
          ),
          const SizedBox(height: 12),
          _Input(
            controller: guests,
            label: 'Guests',
            icon: Icons.groups_outlined,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          _Input(
            controller: notes,
            label: 'Notes',
            icon: Icons.notes_outlined,
            maxLines: 3,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => currentStep = 0),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Back'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: continueToReview,
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Review'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _reviewStep(ColorScheme scheme) {
    final room = selectedRoom;
    final booking = confirmation;
    return _StepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            icon: booking == null
                ? Icons.receipt_long_outlined
                : Icons.verified_outlined,
            title: booking == null ? 'Review booking' : 'Booking received',
            subtitle: booking == null
                ? 'Check the details before submitting'
                : 'Use the reference to follow up with the hotel',
          ),
          const SizedBox(height: 12),
          DecoratedBox(
            decoration: BoxDecoration(
              color: booking == null
                  ? scheme.surfaceContainerHighest
                  : scheme.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  if (booking != null) ...[
                    _SummaryRow('Reference', booking['booking_reference']),
                    _SummaryRow(
                      'Status',
                      titleCase('${booking['status'] ?? '-'}'),
                    ),
                    _SummaryRow(
                      'Payment',
                      titleCase('${booking['payment_status'] ?? '-'}'),
                    ),
                    _SummaryRow('Total', money(booking['total_amount'])),
                    _SummaryRow('Paid', money(booking['paid_amount'])),
                    _SummaryRow('Balance', money(booking['balance'])),
                  ] else ...[
                    _SummaryRow('Hotel', hotel?['name']),
                    _SummaryRow(
                      'Room',
                      room == null ? '-' : 'Room ${room['room_number']}',
                    ),
                    _SummaryRow('Guest', fullName.text.trim()),
                    _SummaryRow('Phone', phone.text.trim()),
                    _SummaryRow('Dates', '$checkIn to $checkOut'),
                    _SummaryRow('Guests', guestCount),
                    _SummaryRow('Estimated total', money(totalAmount)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (booking == null)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() => currentStep = 1),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Back'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: loading ? null : submitBooking,
                    icon: loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_outlined),
                    label: const Text('Submit'),
                  ),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => setState(() {
                  confirmation = null;
                  selectedRoomId = null;
                  currentStep = 0;
                }),
                icon: const Icon(Icons.add),
                label: const Text('New Booking'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _confirmationStep() {
    final booking = confirmation!;
    return Padding(
      padding: const EdgeInsets.only(top: 34),
      child: Column(children: [
        const CircleAvatar(radius: 52, backgroundColor: Color(0xFF167443), child: Icon(Icons.check, color: Colors.white, size: 58)),
        const SizedBox(height: 24),
        Text('Your booking is confirmed!', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: const Color(0xFF167443), fontWeight: FontWeight.w900)),
        const SizedBox(height: 22),
        Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(children: [const Text('Booking ID'), const SizedBox(height: 7), Text('${booking['booking_reference'] ?? '-'}', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900))]))),
        const SizedBox(height: 14),
        if (email.text.trim().isNotEmpty) Text("We've sent the details to\n${email.text.trim()}", textAlign: TextAlign.center),
        const SizedBox(height: 28),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PublicBookingStatusScreen(api: widget.api))), child: const Text('View My Booking'))),
        const SizedBox(height: 9),
        SizedBox(width: double.infinity, child: OutlinedButton(onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst), child: const Text('Back to Hotels'))),
      ]),
    );
  }
}

class _HotelHeader extends StatelessWidget {
  const _HotelHeader({required this.hotel});

  final Map<String, dynamic> hotel;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 180,
        child: Stack(
          fit: StackFit.expand,
          children: [
            NetworkImageView(
              url: hotel['public_image_url']?.toString(),
              fallbackIcon: Icons.hotel_outlined,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.08),
                    Colors.black.withValues(alpha: 0.68),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hotel['name']?.toString() ?? 'Hotel',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [hotel['public_address'], hotel['district']]
                        .where((item) => item != null && '$item'.isNotEmpty)
                        .join(', '),
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.currentStep});

  final int currentStep;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StepDot(label: '1', done: currentStep > 0, active: currentStep == 0),
        Expanded(child: Divider(color: Theme.of(context).colorScheme.primary)),
        _StepDot(label: '2', done: currentStep > 1, active: currentStep == 1),
        Expanded(child: Divider(color: Theme.of(context).colorScheme.primary)),
        _StepDot(label: '3', done: false, active: currentStep == 2),
      ],
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.label,
    required this.done,
    required this.active,
  });

  final String label;
  final bool done;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final selected = done || active;
    return CircleAvatar(
      radius: 14,
      backgroundColor: selected ? primary : Colors.white,
      foregroundColor: selected ? Colors.white : Colors.black54,
      child: done ? const Icon(Icons.check, size: 16) : Text(label),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, color: scheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              Text(subtitle, style: TextStyle(color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      ],
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 4),
              Text(value, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoomOption extends StatelessWidget {
  const _RoomOption({
    required this.room,
    required this.nights,
    required this.selected,
    required this.onTap,
  });

  final Map<String, dynamic> room;
  final int nights;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final price =
        double.tryParse(room['price_per_night']?.toString() ?? '') ?? 0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected
              ? scheme.primaryContainer.withValues(alpha: 0.35)
              : Colors.white,
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Room ${room['room_number'] ?? '-'}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(titleCase(room['room_type']?.toString() ?? 'room')),
                    if ((room['description']?.toString() ?? '').isNotEmpty)
                      Text(
                        room['description'].toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    money(price),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text('$nights night${nights == 1 ? '' : 's'}'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Input extends StatelessWidget {
  const _Input({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value);

  final String label;
  final dynamic value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Flexible(
            child: Text(
              value?.toString() ?? '-',
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.loading, required this.text});

  final bool loading;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            if (loading)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Icon(Icons.search_off_outlined, color: scheme.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
  }
}
