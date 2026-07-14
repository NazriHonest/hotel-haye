import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../shared/formatters.dart';

class PublicBookingStatusScreen extends StatefulWidget {
  const PublicBookingStatusScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<PublicBookingStatusScreen> createState() =>
      _PublicBookingStatusScreenState();
}

class _PublicBookingStatusScreenState extends State<PublicBookingStatusScreen> {
  final reference = TextEditingController();
  final phone = TextEditingController();
  bool loading = false;
  String? error;
  Map<String, dynamic>? booking;

  @override
  void dispose() {
    reference.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> lookup() async {
    final value = reference.text.trim();
    if (value.isEmpty) return;
    setState(() {
      loading = true;
      error = null;
      booking = null;
    });
    try {
      booking = Map<String, dynamic>.from(
        await widget.api.get(
              '/public/bookings/${Uri.encodeComponent(value)}',
              query: {'phone': phone.text.trim()},
            )
            as Map,
      );
    } on ApiException catch (exception) {
      error = exception.message;
    } catch (exception) {
      error = exception.toString();
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2563B9),
        foregroundColor: Colors.white,
        title: const Text('Booking Status'),
      ),
      body: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 20),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
          children: [
          TextField(
            controller: reference,
            decoration: const InputDecoration(
              labelText: 'Booking Reference',
              prefixIcon: Icon(Icons.confirmation_number_outlined),
            ),
            onSubmitted: (_) => lookup(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Phone number',
              helperText: 'Use the number entered when the booking was made',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            onSubmitted: (_) => lookup(),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: loading ? null : lookup,
            icon: loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.search),
            label: const Text('Check Status'),
          ),
          if (error != null) ...[
            const SizedBox(height: 16),
            Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          if (booking != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking!['reference']?.toString() ??
                          booking!['booking_reference']?.toString() ??
                          reference.text.trim(),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const Divider(),
                    for (final key in [
                      'status',
                      'payment_status',
                      'check_in_date',
                      'check_out_date',
                      'number_of_guests',
                      'total_amount',
                      'paid_amount',
                      'balance',
                      'created_at',
                    ])
                      ListTile(
                        dense: true,
                        title: Text(titleCase(key)),
                        subtitle: Text(booking![key]?.toString() ?? '-'),
                      ),
                  ],
                ),
              ),
            ),
          ],
          ],
        ),
      ),
    );
  }
}
