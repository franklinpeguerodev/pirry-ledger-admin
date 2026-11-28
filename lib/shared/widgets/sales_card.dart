import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';

import '../../features/reports/data/sales_repository.dart';
import 'admin_theme.dart';

@Preview(name: 'Ventas en curso', size: Size(360, 200))
Widget salesCardPreview() => Theme(
  data: adminTheme(),
  child: Material(
    child: SalesCard(
      title: 'Ventas en curso',
      subtitle: 'Jornadas abiertas · todas las sucursales',
      sales: const AsyncLoading(),
      onRefresh: () {},
    ),
  ),
);

String formatReportMoney(double value) {
  final parts = value.toStringAsFixed(2).split('.');
  final integer = parts.first.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (match) => '${match[1]},',
  );
  return 'RD\$ $integer.${parts.last}';
}

class SalesCard extends StatelessWidget {
  const SalesCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.sales,
    required this.onRefresh,
    this.showBranches = false,
  });

  final String title;
  final String subtitle;
  final AsyncValue<SalesOverview> sales;
  final VoidCallback onRefresh;
  final bool showBranches;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.bar_chart_rounded),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
                IconButton(
                  tooltip: 'Actualizar',
                  onPressed: sales.isLoading ? null : onRefresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            sales.when(
              skipLoadingOnRefresh: false,
              data: (report) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    formatReportMoney(report.sold),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (showBranches && report.branches.isEmpty)
                    const Text('Sin sucursales en el reporte.'),
                  if (showBranches)
                    for (final branch in report.branches) ...[
                      const SizedBox(height: 16),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          Text(branch.name),
                          Text(formatReportMoney(branch.sold)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: report.sold > 0
                            ? (branch.sold / report.sold).clamp(0, 1)
                            : 0,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(8),
                        color: colors.primary,
                        backgroundColor: colors.surfaceContainerHigh,
                        semanticsLabel:
                            'Proporción de ventas de ${branch.name}',
                      ),
                    ],
                ],
              ),
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: LinearProgressIndicator(
                  semanticsLabel: 'Cargando ventas',
                ),
              ),
              error: (error, stack) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    error is ApiException
                        ? error.message
                        : 'No se pudieron cargar las ventas.',
                  ),
                  TextButton(
                    onPressed: onRefresh,
                    child: const Text('Reintentar'),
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
