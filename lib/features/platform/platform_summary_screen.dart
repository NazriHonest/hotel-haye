import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../shared/formatters.dart';

class PlatformSummaryScreen extends StatefulWidget {
  const PlatformSummaryScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<PlatformSummaryScreen> createState() => _PlatformSummaryScreenState();
}

class _PlatformSummaryScreenState extends State<PlatformSummaryScreen> {
  bool loading = true;
  String? error;
  Map<String, dynamic> summary = {};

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
      summary = Map<String, dynamic>.from(
        await widget.api.get('/platform/reports/summary') as Map,
      );
    } on ApiException catch (exception) {
      error = exception.message;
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
      child: GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: MediaQuery.of(context).size.width > 700 ? 3 : 2,
        childAspectRatio: 1.4,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        children: [
          for (final entry in summary.entries)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      titleCase(entry.key),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      compactNumber(entry.value),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
