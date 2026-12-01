import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import '../../../core/theme/app_formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/hero_metric_card.dart';
import '../data/report_result.dart';
import '../data/reports_repository.dart';
import '../data/sales_dashboard.dart';
import '../data/sales_repository.dart';
import 'report_chart.dart';
import 'report_result_view.dart';

const _months = [
  'Ene',
  'Feb',
  'Mar',
  'Abr',
  'May',
  'Jun',
  'Jul',
  'Ago',
  'Sep',
  'Oct',
  'Nov',
  'Dic',
];
const _monthNames = [
  'Enero',
  'Febrero',
  'Marzo',
  'Abril',
  'Mayo',
  'Junio',
  'Julio',
  'Agosto',
  'Septiembre',
  'Octubre',
  'Noviembre',
  'Diciembre',
];
const _seriesColors = [
  AppColors.danger,
  AppColors.info,
  AppColors.warning,
  AppColors.onSurfaceVariant,
];

class SalesDashboardView extends StatelessWidget {
  const SalesDashboardView({
    required this.query,
    required this.result,
    required this.dashboard,
    required this.onRetry,
    super.key,
  });

  final ReportQuery query;
  final ReportResult? result;
  final SalesDashboard dashboard;
  final VoidCallback onRetry;

  bool get monthly => dashboard.previousEnd != null;

  String get _period => monthly
      ? '${_monthNames[query.from.month - 1]} ${query.from.year}'
      : '${reportDate(query.from)} — ${reportDate(query.to)}';

  String? _variation(ReportResult? previous) {
    final current = result;
    final previousEnd = dashboard.previousEnd;
    if (current == null || previous == null || previousEnd == null) return null;

    final endOfMonth = DateTime(query.to.year, query.to.month + 1, 0);
    if (query.to != endOfMonth && query.to.day != previousEnd.day) return null;

    final amount = reportNumber(current.summary, 'sold');
    final previousAmount = reportNumber(previous.summary, 'sold');
    if (amount == null || previousAmount == null || previousAmount == 0) {
      return null;
    }

    final comparison = (amount - previousAmount) * 100 / previousAmount;
    return '${comparison > 0 ? '+' : ''}${comparison.toStringAsFixed(1)} %';
  }

  @override
  Widget build(BuildContext context) {
    final current = result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (current != null) ...[
          FutureBuilder<ReportResult?>(
            future: dashboard.previous,
            builder: (context, snapshot) =>
                _hero(current, _variation(snapshot.data)),
          ),
          const SizedBox(height: AppSpace.md),
        ],
        _ReportGrid(
          children: [
            if (dashboard.monthly case final monthlyRequest?)
              _panel(
                'Ventas mensuales',
                'Últimos seis meses hasta el ${reportDate(query.to)} · miles de RD\$',
                monthlyRequest,
                _monthlyChart,
              ),
            _panel(
              'Ventas semanales por sucursal',
              '$_period · miles de RD\$',
              dashboard.weekly,
              _weeklyChart,
            ),
            _panel(
              'Ventas diarias acumuladas',
              '$_period por sucursal · miles de RD\$',
              dashboard.daily,
              _dailyChart,
              unavailable: 'Elige un período de hasta 62 días para ver el acumulado diario.',
            ),
            _comparisonPanel(),
            if (current != null && query.productNames.isEmpty)
              _SalesPanel(
                'Cobros por método y sucursal',
                '$_period · RD\$',
                child: _collections(current),
              ),
            _panel(
              'Productos más vendidos',
              '$_period · importe por sucursal en RD\$',
              dashboard.products,
              _products,
            ),
          ],
        ),
        if (current != null) ...[
          const SizedBox(height: AppSpace.md),
          ReportResultView(result: current, showSummary: false),
        ],
      ],
    );
  }

  Widget _hero(ReportResult data, String? variation) {
    final amount = reportNumber(data.summary, 'sold');
    final invoices = reportNumber(data.summary, 'invoiceCount');
    return HeroMetricCard(
      key: const ValueKey('sales-hero'),
      title: 'Ventas · $_period',
      amount: amount == null ? null : formatMoney(amount),
      details: Wrap(
        spacing: AppSpace.xs,
        runSpacing: AppSpace.xs,
        children: [
          if (variation != null)
            _MetricBadge(
              '$variation vs. ${_months[dashboard.previousEnd!.month - 1].toLowerCase()}',
            ),
          if (invoices != null)
            _MetricBadge(invoices == 1 ? '1 factura' : '$invoices facturas'),
        ],
      ),
    );
  }

  Widget _comparisonPanel() => FutureBuilder<ReportResult?>(
    future: dashboard.previous,
    builder: (context, previous) {
      final variation = _variation(previous.data);
      final previousEnd = dashboard.previousEnd;
      return _SalesPanel(
        'Mes vs. mes anterior',
        'Acumulado diario · miles de RD\$${variation == null ? '' : ' · $variation'}',
        child: previousEnd == null
            ? const Text(
                'Usa Este mes, Mes anterior o Elegir mes para ver la comparación.',
              )
            : _panelContent(
                previous,
                (previousResult) => FutureBuilder<ReportResult?>(
                  future: dashboard.daily,
                  builder: (context, current) => _panelContent(
                    current,
                    (currentResult) => _comparisonChart(
                      currentResult,
                      previousResult,
                      previousEnd,
                    ),
                  ),
                ),
              ),
      );
    },
  );

  Widget _panel(
    String title,
    String subtitle,
    Future<ReportResult?>? request,
    Widget Function(ReportResult) chart, {
    String? unavailable,
  }) => _SalesPanel(
    title,
    subtitle,
    child: request == null
        ? Text(unavailable ?? 'Sin datos en el período.')
        : FutureBuilder<ReportResult?>(
            future: request,
            builder: (context, snapshot) => _panelContent(snapshot, chart),
          ),
  );

  Widget _panelContent(
    AsyncSnapshot<ReportResult?> snapshot,
    Widget Function(ReportResult) chart,
  ) {
    final data = snapshot.data;
    if (snapshot.connectionState != ConnectionState.done) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LinearProgressIndicator(semanticsLabel: 'Cargando gráfica'),
          if (data != null) ...[
            const SizedBox(height: AppSpace.xs),
            chart(data),
          ],
        ],
      );
    }
    if (data != null) return chart(data);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('No se pudo cargar esta gráfica.'),
        TextButton(onPressed: onRetry, child: const Text('Reintentar')),
      ],
    );
  }

  Widget _monthlyChart(ReportResult report) {
    final values = {
      for (final row in report.details) row.title: row.number('sold'),
    };
    final months = [
      for (var i = 5; i >= 0; i--)
        DateTime(query.from.year, query.from.month - i),
    ];
    return ReportChart(
      labels: [for (final month in months) _months[month.month - 1]],
      series: [
        (
          label: 'Ventas',
          color: AppColors.danger,
          values: [for (final month in months) values[reportDate(month)]],
        ),
      ],
    );
  }

  Widget _weeklyChart(ReportResult report) {
    final weeks = [
      for (
        var week = _shiftDate(query.from, 1 - query.from.weekday);
        !week.isAfter(query.to);
        week = _shiftDate(week, 7)
      )
        week,
    ];
    final periods = weeks.map(reportDate).toList();
    return ReportChart(
      labels: [for (var i = 1; i <= weeks.length; i++) 'S$i'],
      detailLabels: [
        for (final week in weeks)
          '${reportDate(week.isBefore(query.from) ? query.from : week)} — ${reportDate(_shiftDate(week, 6).isAfter(query.to) ? query.to : _shiftDate(week, 6))}',
      ],
      series: [
        for (final (i, branch) in report.branches.indexed)
          (
            label: branch.title,
            color: _seriesColors[i % _seriesColors.length],
            values: _periodValues(branch.rows, periods),
          ),
      ],
    );
  }

  Widget _dailyChart(ReportResult report) {
    final dates = _dates(query.from, query.to);
    final periods = dates.map(reportDate).toList();
    return ReportChart(
      labels: [
        for (final date in dates) monthly ? '${date.day}' : _shortDate(date),
      ],
      detailLabels: periods,
      labelIndices: _dayTicks(dates.length),
      totals: [for (final branch in report.branches) branch.number('sold')],
      lines: true,
      series: [
        for (final (i, branch) in report.branches.indexed)
          (
            label: branch.title,
            color: _seriesColors[i % _seriesColors.length],
            values: _accumulate(_periodValues(branch.rows, periods)),
          ),
      ],
    );
  }

  Widget _comparisonChart(
    ReportResult current,
    ReportResult previous,
    DateTime previousEnd,
  ) {
    final priorDates = _dates(
      DateTime(previousEnd.year, previousEnd.month),
      previousEnd,
    );
    final dates = _dates(query.from, query.to);
    final length = math.max(priorDates.length, dates.length);
    List<num?> aligned(ReportResult report, List<DateTime> days) => [
      ..._accumulate(
        _periodValues(report.details, days.map(reportDate).toList()),
      ),
      for (var i = days.length; i < length; i++) null,
    ];
    return ReportChart(
      labels: [for (var i = 1; i <= length; i++) '$i'],
      detailLabels: [
        for (var i = 0; i < length; i++)
          [
            if (i < dates.length) reportDate(dates[i]),
            if (i < priorDates.length) reportDate(priorDates[i]),
          ].join(' · '),
      ],
      labelIndices: _dayTicks(length),
      totals: [
        reportNumber(current.summary, 'sold'),
        reportNumber(previous.summary, 'sold'),
      ],
      lines: true,
      dashedSeries: 1,
      series: [
        (
          label: _monthNames[query.from.month - 1],
          color: AppColors.danger,
          values: aligned(current, dates),
        ),
        (
          label: _monthNames[previousEnd.month - 1],
          color: AppColors.onSurfaceVariant,
          values: aligned(previous, priorDates),
        ),
      ],
    );
  }

  Widget _collections(ReportResult result) {
    const methods = [
      ('cash', 'Efectivo'),
      ('confirmedTransfers', 'Transf. confirmadas'),
      ('pendingTransfers', 'Transf. pendientes'),
      ('debt', 'Fiado'),
    ];
    final breakdowns = [
      for (final branch in result.branches)
        (
          branch: branch,
          values: [for (final (key, _) in methods) branch.number(key)],
        ),
    ];
    if (breakdowns.isEmpty ||
        breakdowns.every((row) => row.values.every((value) => value == null))) {
      return const Text('Sin datos de cobros en el período.');
    }
    final max = breakdowns
        .map(
          (row) => row.values.whereType<num>().fold<num>(
            0,
            (a, b) => a + math.max(0, b),
          ),
        )
        .fold<num>(0, math.max);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpace.md,
          runSpacing: AppSpace.xxs,
          children: [
            for (final (i, method) in methods.indexed)
              ChartLegend(color: _seriesColors[i], label: method.$2),
          ],
        ),
        for (final row in breakdowns) ...[
          const SizedBox(height: AppSpace.sm),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpace.xs,
            children: [
              Text(row.branch.title, style: AppType.section),
              if (row.values.every((value) => value != null))
                Text(
                  formatMoney(
                    row.values.whereType<num>().fold<num>(0, (a, b) => a + b),
                  ),
                  style: AppType.section.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          _BreakdownBar(values: row.values, max: max),
          const SizedBox(height: AppSpace.xxs),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.xxs,
            children: [
              for (final (i, value) in row.values.indexed)
                Semantics(
                  label:
                      '${methods[i].$2}: ${value == null ? 'Sin datos' : formatMoney(value)}',
                  excludeSemantics: true,
                  child: ChartLegend(
                    color: _seriesColors[i],
                    label: value == null ? 'Sin datos' : formatMoney(value),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _products(ReportResult report) {
    final ranked = [
      for (final product in report.details)
        if (product.number('amount') case final amount?)
          (name: product.title, amount: amount),
    ]..sort((a, b) => b.amount.compareTo(a.amount));
    if (ranked.isEmpty) return const Text('Sin productos en el período.');
    final top = ranked.take(5).toList();
    final branchValues = [
      for (final branch in report.branches)
        {for (final row in branch.rows) row.title: row.number('amount')},
    ];
    final max = branchValues
        .expand((branch) => top.map((product) => branch[product.name]))
        .whereType<num>()
        .fold<num>(0, math.max);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpace.md,
          runSpacing: AppSpace.xxs,
          children: [
            for (final (i, branch) in report.branches.indexed)
              ChartLegend(
                color: _seriesColors[i % _seriesColors.length],
                label: branch.title,
              ),
          ],
        ),
        for (final product in top) ...[
          const SizedBox(height: AppSpace.sm),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpace.sm,
            children: [
              Text(product.name, style: AppType.section),
              Text(formatMoney(product.amount)),
            ],
          ),
          for (final (i, values) in branchValues.indexed)
            if (values[product.name] case final amount?)
              Semantics(
                label: '${report.branches[i].title}: ${formatMoney(amount)}',
                excludeSemantics: true,
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpace.xxs),
                  child: Row(
                    children: [
                      Expanded(
                        child: _BreakdownBar(
                          values: [amount],
                          max: max,
                          colorOffset: i,
                          height: AppSpace.xs,
                        ),
                      ),
                      const SizedBox(width: AppSpace.xs),
                      Text(formatMoney(amount)),
                    ],
                  ),
                ),
              ),
        ],
      ],
    );
  }
}

String _shortDate(DateTime date) => '${date.day}/${date.month}';

DateTime _shiftDate(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

List<int> _dayTicks(int days) => [
  0,
  for (var day = 10; day <= days - 5; day += 10) day - 1,
  if (days > 1) days - 1,
];

List<DateTime> _dates(DateTime from, DateTime to) => [
  for (
    var date = from;
    !date.isAfter(to);
    date = DateTime(date.year, date.month, date.day + 1)
  )
    date,
];

List<num?> _periodValues(List<ReportEntry> rows, List<String> periods) {
  final values = {for (final row in rows) row.title: row.number('sold')};
  return [for (final period in periods) values[period]];
}

List<num?> _accumulate(List<num?> values) {
  num total = 0;
  return [for (final value in values) value == null ? null : (total += value)];
}

class _ReportGrid extends StatelessWidget {
  const _ReportGrid({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final twoColumns =
          constraints.maxWidth >= 720 &&
          MediaQuery.textScalerOf(context).scale(14) <= 20;
      return Wrap(
        spacing: AppSpace.md,
        runSpacing: AppSpace.md,
        children: [
          for (final child in children)
            SizedBox(
              width: twoColumns
                  ? (constraints.maxWidth - AppSpace.md) / 2
                  : constraints.maxWidth,
              child: child,
            ),
        ],
      );
    },
  );
}

class _SalesPanel extends StatelessWidget {
  const _SalesPanel(this.title, this.subtitle, {required this.child});
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        const SizedBox(height: AppSpace.xxs),
        Text(
          subtitle,
          style: const TextStyle(color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpace.sm),
        child,
      ],
    ),
  );
}

class _MetricBadge extends StatelessWidget {
  const _MetricBadge(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const ShapeDecoration(
      color: AppColors.brandPanelInset,
      shape: StadiumBorder(),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.xs,
      ),
      child: Text(label, style: const TextStyle(color: AppColors.onSurface)),
    ),
  );
}

class _BreakdownBar extends StatelessWidget {
  const _BreakdownBar({
    required this.values,
    required this.max,
    this.colorOffset = 0,
    this.height = AppSpace.screen,
  });
  final List<num?> values;
  final num max;
  final int colorOffset;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.pill),
    child: ColoredBox(
      color: AppColors.surfaceHighest,
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            for (final (i, value) in values.indexed)
              if (value != null && value > 0 && max > 0)
                SizedBox(
                  width: constraints.maxWidth * (value / max),
                  height: height,
                  child: ColoredBox(
                    color:
                        _seriesColors[(i + colorOffset) % _seriesColors.length],
                  ),
                ),
            SizedBox(height: height),
          ],
        ),
      ),
    ),
  );
}

@Preview(name: 'Reportes · teléfono', size: Size(360, 800))
@Preview(name: 'Reportes · tablet vertical', size: Size(800, 1280))
@Preview(name: 'Reportes · tablet horizontal', size: Size(1280, 800))
Widget salesDashboardPreview() {
  final query = ReportQuery(
    kind: ReportKind.sales,
    from: DateTime(2026, 11),
    to: DateTime(2026, 11, 30),
  );
  final dates = [for (var day = 1; day <= 30; day++) DateTime(2026, 11, day)];
  final result = _previewSales(dates, 310000, 250000);
  return MaterialApp(
    theme: pirryDesignTheme,
    home: Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.screen),
        children: [
          SalesDashboardView(
            query: query,
            result: result,
            onRetry: () {},
            dashboard: SalesDashboard(
              monthly: Future.value(
                _previewSales(
                  [
                    for (var month = 6; month <= 11; month++)
                      DateTime(2026, month),
                  ],
                  1600000,
                  1300000,
                ),
              ),
              weekly: Future.value(
                _previewSales(
                  [
                    for (var day = 2; day <= 30; day += 7)
                      DateTime(2026, 11, day),
                  ],
                  310000,
                  250000,
                ),
              ),
              daily: Future.value(result),
              previous: Future.value(
                _previewSales(
                  [for (var day = 1; day <= 31; day++) DateTime(2026, 10, day)],
                  293000,
                  238000,
                ),
              ),
              products: Future.value(
                ReportResult.fromJson(ReportKind.products, {
                  'totals': {'amount': 116000},
                  'products': [
                    {'name': 'La Pirry burger', 'amount': 116000},
                  ],
                  'branches': [
                    for (final (name, amount) in [
                      ('Pirry Duarte', 64000),
                      ('Pirry Centro', 52000),
                    ])
                      {
                        'branchId': name,
                        'branchName': name,
                        'totals': {'amount': amount},
                        'rows': [
                          {'name': 'La Pirry burger', 'amount': amount},
                        ],
                      },
                  ],
                }),
              ),
              previousEnd: DateTime(2026, 10, 31),
            ),
          ),
        ],
      ),
    ),
  );
}

ReportResult _previewSales(
  List<DateTime> dates,
  int firstTotal,
  int secondTotal,
) {
  const firstMethods = {
    'cash': 140000,
    'confirmedTransfers': 120000,
    'pendingTransfers': 20000,
    'debt': 30000,
  };
  const secondMethods = {
    'cash': 110000,
    'confirmedTransfers': 100000,
    'pendingTransfers': 15000,
    'debt': 25000,
  };
  final total = firstTotal + secondTotal;
  return ReportResult.fromJson(ReportKind.sales, {
    'totals': {'sold': total, 'invoiceCount': 1246},
    'periods': [
      for (final date in dates)
        {
          'period': reportDate(date),
          'totals': {'sold': total / dates.length},
        },
    ],
    'branches': [
      for (final (name, sold, methods) in [
        ('Pirry Duarte', firstTotal, firstMethods),
        ('Pirry Centro', secondTotal, secondMethods),
      ])
        {
          'branchId': name,
          'branchName': name,
          'totals': {'sold': sold, 'methods': methods},
          'rows': [
            for (final date in dates)
              {'period': reportDate(date), 'sold': sold / dates.length},
          ],
        },
    ],
  });
}
