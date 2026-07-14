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
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      summary = Map<String, dynamic>.from(await widget.api.get('/platform/reports/summary') as Map);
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
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: const Color(0xFFF5F7F6),
      child: RefreshIndicator(
        onRefresh: load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
              sliver: SliverToBoxAdapter(
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Monitor hotels, users, and activity across Hotel Haye.', style: TextStyle(color: scheme.onSurfaceVariant)),
                  ])),
                  IconButton.filledTonal(onPressed: loading ? null : load, icon: const Icon(Icons.refresh), tooltip: 'Refresh dashboard'),
                ]),
              ),
            ),
            if (loading)
              const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
            else if (error != null)
              SliverFillRemaining(
                child: Center(child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.cloud_off_outlined, size: 48, color: scheme.error),
                    const SizedBox(height: 14),
                    Text('Dashboard unavailable', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text(error!, textAlign: TextAlign.center, style: TextStyle(color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 18),
                    FilledButton.icon(onPressed: load, icon: const Icon(Icons.refresh), label: const Text('Try again')),
                  ])),
                )),
              )
            else ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                sliver: SliverLayoutBuilder(builder: (context, constraints) {
                  final width = constraints.crossAxisExtent;
                  final count = width >= 1050 ? 4 : 2;
                  return SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: count,
                      mainAxisExtent: width < 420 ? 142 : 154,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final entry = summary.entries.elementAt(index);
                      return _MetricCard(label: titleCase(entry.key), value: compactNumber(entry.value), index: index);
                    }, childCount: summary.length),
                  );
                }),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 48),
                sliver: SliverToBoxAdapter(child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    Container(width: 46, height: 46, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .14), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.shield_outlined, color: Colors.white)),
                    const SizedBox(width: 16),
                    const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Platform operations are online', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
                      SizedBox(height: 3),
                      Text('Use Audit Logs to review administrative activity and Roles to control access.', style: TextStyle(color: Color(0xFFD1FAE5))),
                    ])),
                  ]),
                )),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value, required this.index});
  final String label;
  final String value;
  final int index;

  static const icons = [Icons.apartment_outlined, Icons.groups_outlined, Icons.verified_user_outlined, Icons.event_note_outlined, Icons.payments_outlined, Icons.analytics_outlined];
  static const colors = [Color(0xFF166534), Color(0xFF1D4ED8), Color(0xFF7C3AED), Color(0xFFB45309), Color(0xFF0F766E), Color(0xFFBE123C)];

  @override
  Widget build(BuildContext context) {
    final color = colors[index % colors.length];
    return Card(child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 40, height: 40, decoration: BoxDecoration(color: color.withValues(alpha: .1), borderRadius: BorderRadius.circular(10)), child: Icon(icons[index % icons.length], color: color, size: 21)),
          const Spacer(),
          Icon(Icons.arrow_outward, size: 18, color: Theme.of(context).colorScheme.outline),
        ]),
        const Spacer(),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 3),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ]),
    ));
  }
}
