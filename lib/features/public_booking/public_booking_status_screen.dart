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
  bool loading = false;
  String? error;
  Map<String, dynamic>? booking;

  @override
  void dispose() {
    reference.dispose();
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
        await widget.api.get('/public/bookings/$value') as Map,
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
      appBar: AppBar(title: const Text('Booking Status')),
      body: ListView(
        padding: const EdgeInsets.all(16),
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
    );
  }
}
