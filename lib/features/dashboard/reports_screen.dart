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
    final scheme = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 40),
        children: [
          if (widget.dashboardOnly) ...[
            Text('Good morning', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text("Here's your hotel overview", style: TextStyle(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 18),
          ],
          for (final section in data.entries) ...[
            if (!widget.dashboardOnly) ...[
              Text(section.key, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
            ],
            LayoutBuilder(
              builder: (context, constraints) => GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: constraints.maxWidth >= 720 ? 4 : 2,
                childAspectRatio: 1.28,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                children: [
                  for (final item in (section.value as Map).entries)
                    _ReportMetric(label: titleCase(item.key.toString()), value: display(item.value)),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
          if (!widget.dashboardOnly) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Text('Performance trend', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)), const Spacer(), const Icon(Icons.more_horiz)]),
                  const SizedBox(height: 18),
                  SizedBox(height: 150, width: double.infinity, child: CustomPaint(painter: _TrendPainter(scheme.primary))),
                ]),
              ),
            ),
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

class _ReportMetric extends StatelessWidget {
  const _ReportMetric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
          const Spacer(),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text('Live report value', style: TextStyle(color: scheme.primary, fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  const _TrendPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final points = <Offset>[
      Offset(0, size.height * .82), Offset(size.width * .12, size.height * .68), Offset(size.width * .24, size.height * .75),
      Offset(size.width * .38, size.height * .45), Offset(size.width * .52, size.height * .58), Offset(size.width * .66, size.height * .30),
      Offset(size.width * .8, size.height * .42), Offset(size.width, size.height * .08),
    ];
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) { line.lineTo(point.dx, point.dy); }
    final fill = Path.from(line)..lineTo(size.width, size.height)..lineTo(0, size.height)..close();
    canvas.drawPath(fill, Paint()..color = color.withValues(alpha: .10));
    canvas.drawPath(line, Paint()..color = color..strokeWidth = 2.2..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) => oldDelegate.color != color;
}
