import 'package:flutter/material.dart';

import '../../../shared/widgets/sales_card.dart';
import '../data/report_result.dart';

class ReportResultView extends StatelessWidget {
  const ReportResultView({required this.result, super.key});
  final ReportResult result;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ReportFigures(values: result.summary),
          ),
        ),
        if (result.details.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Detalle del conjunto',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final entry in result.details) _EntryTile(entry: entry),
        ],
        const SizedBox(height: 16),
        Text('Por sucursal', style: Theme.of(context).textTheme.titleMedium),
        if (result.branches.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Sin sucursales en el reporte.'),
          ),
        for (final entry in result.branches) _EntryTile(entry: entry),
      ],
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry});
  final ReportEntry entry;

  @override
  Widget build(BuildContext context) => Card(
    child: ExpansionTile(
      title: Text(entry.title),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        ReportFigures(values: entry.values),
        for (final row in entry.rows) _EntryTile(entry: row),
      ],
    ),
  );
}

class ReportFigures extends StatelessWidget {
  const ReportFigures({required this.values, super.key});
  final List<ReportValue> values;

  String _format(ReportValue item) => switch (item.format) {
    ReportValueFormat.money => formatReportMoney(
      (item.value as num).toDouble(),
    ),
    ReportValueFormat.percent => '${(item.value as num).toStringAsFixed(2)} %',
    ReportValueFormat.boolean => item.value == true ? 'Sí' : 'No',
    ReportValueFormat.date =>
      '${DateTime.parse(item.value as String).toUtc().subtract(const Duration(hours: 4)).toString().substring(0, 19)} (RD)',
    _ => item.value.toString(),
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final item in values)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16,
            runSpacing: 4,
            children: [
              Text(item.label, style: Theme.of(context).textTheme.bodyMedium),
              SelectableText(
                _format(item),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
