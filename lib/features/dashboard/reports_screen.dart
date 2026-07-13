import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../shared/formatters.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({
    super.key,
    required this.api,
    this.dashboardOnly = false,
  });

  final ApiClient api;
  final bool dashboardOnly;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  bool loading = true;
  String? error;
  final data = <String, dynamic>{};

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
      data.clear();
      data['Dashboard'] = await widget.api.get('/reports/dashboard');
      if (!widget.dashboardOnly) {
        data['Booking Totals'] = await widget.api.get('/reports/bookings');
        data['Revenue'] = await widget.api.get('/reports/revenue');
        data['Expenses'] = await widget.api.get('/reports/expenses');
        data['Profit Loss'] = await widget.api.get('/reports/profit-loss');
        data['Occupancy'] = await widget.api.get('/reports/occupancy');
        data['Salaries'] = await widget.api.get('/reports/salaries');
      }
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
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) {
      return Center(
        child: Padding(padding: const EdgeInsets.all(24), child: Text(error!)),
      );
    }
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final section in data.entries) ...[
            Text(section.key, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in (section.value as Map).entries)
                  SizedBox(
                    width: 170,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              titleCase(item.key.toString()),
                              style: Theme.of(context).textTheme.labelMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              display(item.value),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
          ],
        ],
      ),
    );
  }

  String display(dynamic value) {
    if (value is num) return compactNumber(value);
    return value?.toString() ?? '-';
  }
}
