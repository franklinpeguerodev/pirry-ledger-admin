import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import '../../../core/theme/app_formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../data/report_result.dart';

const _entryShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg)),
);

class ReportResultView extends StatelessWidget {
  const ReportResultView({
    required this.result,
    this.showSummary = true,
    super.key,
  });
  final ReportResult result;
  final bool showSummary;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showSummary)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const _ReportIcon(Icons.summarize_outlined),
                    const SizedBox(width: AppSpace.sm),
                    Expanded(
                      child: Text(
                        'Totales del conjunto',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                if (result.summary.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.sm),
                  _FigurePanel(values: result.summary),
                ],
              ],
            ),
          )
        else
          _EntryTile(
            entry: ReportEntry('Totales del conjunto', result.summary),
            icon: Icons.summarize_outlined,
          ),
        if (result.details.isNotEmpty) ...[
          const SizedBox(height: AppSpace.md),
          Text(
            'Detalle del conjunto',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final entry in result.details) _EntryTile(entry: entry),
        ],
        const SizedBox(height: AppSpace.md),
        Text('Por sucursal', style: Theme.of(context).textTheme.titleMedium),
        if (result.branches.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Sin sucursales en el reporte.'),
          ),
        for (final entry in result.branches)
          _EntryTile(entry: entry, icon: Icons.storefront_outlined),
      ],
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry, this.icon = Icons.list_alt_outlined});
  final ReportEntry entry;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.xs),
    child: AppCard(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        shape: _entryShape,
        collapsedShape: _entryShape,
        clipBehavior: Clip.antiAlias,
        iconColor: AppColors.onSurface,
        collapsedIconColor: AppColors.onSurfaceVariant,
        leading: _ReportIcon(icon),
        title: Text(
          entry.title,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(
          AppSpace.md,
          0,
          AppSpace.md,
          AppSpace.md,
        ),
        children: [
          if (entry.values.isNotEmpty) _FigurePanel(values: entry.values),
          for (final row in entry.rows) _EntryTile(entry: row),
        ],
      ),
    ),
  );
}

class _ReportIcon extends StatelessWidget {
  const _ReportIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.surfaceHigh,
      shape: BoxShape.circle,
    ),
    child: SizedBox.square(
      dimension: AppSpace.xl,
      child: Icon(
        icon,
        color: AppColors.onSurfaceVariant,
        size: AppSpace.screen,
      ),
    ),
  );
}

class _FigurePanel extends StatelessWidget {
  const _FigurePanel({required this.values});

  final List<ReportValue> values;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.surfaceHigh,
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.xs,
      ),
      child: ReportFigures(values: values, emphasizeValues: true),
    ),
  );
}

class ReportFigures extends StatelessWidget {
  const ReportFigures({
    required this.values,
    this.emphasizeValues = false,
    super.key,
  });
  final List<ReportValue> values;
  final bool emphasizeValues;

  String _format(ReportValue item) => switch (item.format) {
    ReportValueFormat.money => formatMoney(item.value as num),
    ReportValueFormat.percent => '${(item.value as num).toStringAsFixed(2)} %',
    ReportValueFormat.boolean => item.value == true ? 'Sí' : 'No',
    ReportValueFormat.date =>
      '${DateTime.parse(item.value as String).toUtc().subtract(const Duration(hours: 4)).toString().substring(0, 19)} (RD)',
    _ => item.value.toString(),
  };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final labelStyle = textTheme.bodyMedium?.copyWith(
      color: emphasizeValues ? AppColors.onSurfaceVariant : null,
    );
    final valueStyle =
        (emphasizeValues ? textTheme.bodyMedium : textTheme.titleSmall)
            ?.copyWith(
              color: emphasizeValues ? AppColors.onSurface : null,
              fontWeight: emphasizeValues ? FontWeight.w700 : null,
              fontFeatures: const [FontFeature.tabularFigures()],
            );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in values)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpace.md,
              runSpacing: AppSpace.xxs,
              children: [
                Text(item.label, style: labelStyle),
                SelectableText(_format(item), style: valueStyle),
              ],
            ),
          ),
      ],
    );
  }
}

@Preview(name: 'Tarjetas de Reportes', size: Size(390, 600))
Widget reportResultPreview() => MaterialApp(
  theme: pirryDesignTheme,
  home: Scaffold(
    body: ListView(
      padding: const EdgeInsets.all(AppSpace.screen),
      children: const [
        ReportResultView(
          result: ReportResult(
            summary: [
              ReportValue('Efectivo', 140000, ReportValueFormat.money),
              ReportValue(
                'Transferencias confirmadas',
                120000,
                ReportValueFormat.money,
              ),
            ],
            branches: [
              ReportEntry('Pirry Duarte', [
                ReportValue('Efectivo', 140000, ReportValueFormat.money),
              ]),
            ],
            details: [],
          ),
        ),
      ],
    ),
  ),
);
