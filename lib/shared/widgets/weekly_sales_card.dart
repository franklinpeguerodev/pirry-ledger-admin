import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/reports/data/sales_repository.dart';
import 'admin_theme.dart';
import 'sales_card.dart';

class WeeklySalesCard extends StatelessWidget {
  const WeeklySalesCard({
    required this.report,
    required this.onRefresh,
    super.key,
  });

  final AsyncValue<WeeklySalesOverview> report;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final range = report.valueOrNull;
    final period = range == null
        ? 'Lunes hasta hoy'
        : '${reportDate(range.from)} — ${reportDate(range.to)}';
    return SalesCard(
      title: 'Ventas de esta semana',
      subtitle: '$period\nJornadas cerradas · todas las sucursales',
      sales: report.whenData((value) => value.sales),
      onRefresh: onRefresh,
    );
  }
}

@Preview(name: 'Ventas de esta semana', size: Size(360, 240))
Widget weeklySalesCardPreview() => Theme(
  data: adminTheme(),
  child: Material(
    child: WeeklySalesCard(
      report: AsyncData(
        WeeklySalesOverview(
          from: DateTime.utc(2026, 11, 23),
          to: DateTime.utc(2026, 11, 27),
          sales: const SalesOverview(sold: 12500, branches: []),
        ),
      ),
      onRefresh: () {},
    ),
  ),
);
