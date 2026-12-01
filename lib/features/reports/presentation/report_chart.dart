import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../core/theme/app_formatters.dart';
import '../../../core/theme/app_tokens.dart';

typedef ChartSeries = ({String label, Color color, List<num?> values});

final _axisNumber = NumberFormat('#,##0.#####', 'en_US');
final _legendNumber = NumberFormat('#,##0.#', 'en_US');

String formatChartTotal(num amount) => _legendNumber.format(amount / 1000);

class ReportChart extends StatelessWidget {
  const ReportChart({
    required this.labels,
    required this.series,
    this.lines = false,
    this.dashedSeries,
    this.detailLabels,
    this.labelIndices,
    this.totals,
    super.key,
  });

  final List<String> labels;
  final List<ChartSeries> series;
  final bool lines;
  final int? dashedSeries;
  final List<String>? detailLabels;
  final List<int>? labelIndices;
  final List<num?>? totals;

  @override
  Widget build(BuildContext context) {
    final values = series.expand((item) => item.values.whereType<num>());
    if (values.isEmpty) return const Text('Sin datos en el período.');
    final axisStyle = Theme.of(context).textTheme.bodySmall!.copyWith(
      color: AppColors.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (detailLabels != null)
          Row(
            children: [
              Expanded(child: _legend(context)),
              IconButton(
                tooltip: 'Ver valores',
                onPressed: () => _showValues(context),
                icon: const Icon(
                  Icons.list_alt_outlined,
                  size: AppSpace.screen,
                ),
                color: AppColors.onSurfaceVariant,
              ),
            ],
          ),
        const SizedBox(height: AppSpace.sm),
        ExcludeSemantics(
          child: SizedBox(
            height: 164 + MediaQuery.textScalerOf(context).scale(14),
            child: CustomPaint(
              painter: _ReportPlot(
                labels: labels,
                series: series,
                lines: lines,
                dashedSeries: dashedSeries,
                labelIndices: labelIndices,
                minimum: values.fold<num>(0, math.min).toDouble(),
                maximum: values.fold<num>(0, math.max).toDouble(),
                style: axisStyle,
                scaler: MediaQuery.textScalerOf(context),
              ),
            ),
          ),
        ),
        if (detailLabels == null)
          ExpansionTile(
            shape: const RoundedRectangleBorder(),
            tilePadding: EdgeInsets.zero,
            title: const Text('Ver valores'),
            children: [_ChartValues(labels: labels, series: series)],
          ),
      ],
    );
  }

  Widget _legend(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: AppColors.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Wrap(
      spacing: AppSpace.sm,
      runSpacing: AppSpace.xxs,
      children: [
        for (final (index, item) in series.indexed)
          ChartLegend(
            color: item.color,
            label: switch (totals?[index]) {
              final num total => '${item.label} · ${formatChartTotal(total)}',
              null => item.label,
            },
            marker: index == dashedSeries ? '┄' : '●',
            style: style,
          ),
      ],
    );
  }

  Future<void> _showValues(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: FractionallySizedBox(
        heightFactor: .7,
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
          itemCount: labels.length + 1,
          itemBuilder: (context, index) => index == 0
              ? Text(
                  'Valores de la gráfica',
                  style: Theme.of(context).textTheme.titleLarge,
                )
              : _ChartValue(
                  label: detailLabels![index - 1],
                  series: series,
                  index: index - 1,
                ),
        ),
      ),
    ),
  );
}

class _ChartValues extends StatelessWidget {
  const _ChartValues({required this.labels, required this.series});

  final List<String> labels;
  final List<ChartSeries> series;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (index, label) in labels.indexed)
        _ChartValue(label: label, series: series, index: index),
    ],
  );
}

class _ChartValue extends StatelessWidget {
  const _ChartValue({
    required this.label,
    required this.series,
    required this.index,
  });

  final String label;
  final List<ChartSeries> series;
  final int index;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    subtitle: SelectableText(
      [
        for (final item in series)
          '${item.label} · ${item.values[index] == null ? 'Sin datos' : formatMoney(item.values[index]!)}',
      ].join('\n'),
    ),
  );
}

class ChartLegend extends StatelessWidget {
  const ChartLegend({
    required this.color,
    required this.label,
    this.marker = '●',
    this.style,
    super.key,
  });

  final Color color;
  final String label;
  final String marker;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      style: style,
      children: [
        TextSpan(
          text: '$marker  ',
          semanticsLabel: '',
          style: TextStyle(color: color),
        ),
        TextSpan(text: label),
      ],
    ),
  );
}

class _ReportPlot extends CustomPainter {
  const _ReportPlot({
    required this.labels,
    required this.series,
    required this.lines,
    required this.dashedSeries,
    required this.labelIndices,
    required this.minimum,
    required this.maximum,
    required this.style,
    required this.scaler,
  });

  final List<String> labels;
  final List<ChartSeries> series;
  final bool lines;
  final int? dashedSeries;
  final List<int>? labelIndices;
  final double minimum;
  final double maximum;
  final TextStyle style;
  final TextScaler scaler;

  TextPainter _label(String text) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
  )..layout();

  double _labelWidth(String text) {
    final label = _label(text);
    final width = label.width;
    label.dispose();
    return width;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final distance = maximum - minimum;
    final target = distance == 0 ? 1000 : distance * (lines ? .48 : .5);
    final magnitude = math.pow(10, (math.log(target) / math.ln10).floor());
    final tickSize =
        const [
          1.0,
          1.5,
          2.0,
          2.5,
          3.0,
          4.0,
          5.0,
          6.0,
          8.0,
          10.0,
        ].firstWhere((factor) => factor * magnitude >= target) *
        magnitude;
    final firstTick = (minimum / tickSize).floor();
    final lastTick = lines
        ? (maximum / tickSize + .92).floor()
        : (maximum / tickSize).ceil();
    final upperTick = firstTick == lastTick ? lastTick + 2 : lastTick;
    final ceiling = math.max(maximum * 1.04, upperTick * tickSize);
    final floor = firstTick * tickSize;
    final ticks = [for (var i = upperTick; i >= firstTick; i--) i * tickSize];
    final tickLabels = [
      for (final value in ticks) _label(_axisNumber.format(value / 1000)),
    ];
    final left =
        tickLabels.map((label) => label.width).reduce(math.max) + AppSpace.xs;
    final right = size.width - AppSpace.xs;
    final top = tickLabels.first.height / 2;
    final bottom = size.height - tickLabels.first.height - AppSpace.sm;
    if (right <= left || bottom <= top) {
      for (final label in tickLabels) {
        label.dispose();
      }
      return;
    }
    double y(num value) =>
        bottom - (value - floor) / (ceiling - floor) * (bottom - top);
    final grid = Paint()..color = AppColors.surfaceHighest;
    for (var i = 0; i < ticks.length; i++) {
      final height = y(ticks[i]);
      tickLabels[i].paint(
        canvas,
        Offset(left - AppSpace.xs - tickLabels[i].width, height - top),
      );
      for (var x = left; x < right; x += AppSpace.xs) {
        canvas.drawLine(
          Offset(x, height),
          Offset(math.min(x + AppSpace.xxs, right), height),
          grid,
        );
      }
    }
    final step = (right - left) / labels.length;
    double xAt(int index) => lines && labels.length > 1
        ? left + index * (right - left) / (labels.length - 1)
        : left + (index + .5) * step;
    final widestLabel = labels.map(_labelWidth).reduce(math.max);
    final labelStride = math.max(
      1,
      ((widestLabel + AppSpace.xs) / step).ceil(),
    );
    final ticksX =
        labelIndices ??
        [for (var i = 0; i < labels.length; i += labelStride) i];
    var occupied = 0.0;
    for (final i in ticksX) {
      final label = _label(labels[i]);
      final x = (xAt(i) - label.width / 2).clamp(
        0.0,
        math.max(0.0, size.width - label.width),
      );
      if (x >= occupied) {
        label.paint(canvas, Offset(x.toDouble(), bottom + AppSpace.xs));
        occupied = x + label.width + AppSpace.xxs;
      }
      label.dispose();
    }
    for (var j = 0; j < series.length; j++) {
      final item = series[j];
      final paint = Paint()..color = item.color;
      final stroke = Paint()
        ..color = item.color
        ..strokeWidth = j == 0 ? 3 : 2
        ..strokeCap = StrokeCap.round;
      final barWidth = math.min(32.0, step * .74 / series.length);
      Offset? previous;
      for (var i = 0; i < item.values.length; i++) {
        final value = item.values[i];
        if (value == null) {
          previous = null;
          continue;
        }
        final center = xAt(i);
        final point = Offset(center, y(value));
        if (lines) {
          if (previous != null) {
            if (j == dashedSeries) {
              final delta = point - previous;
              final length = delta.distance;
              for (var d = 0.0; d < length; d += AppSpace.xs) {
                canvas.drawLine(
                  previous + delta * (d / length),
                  previous +
                      delta * (math.min(d + AppSpace.xxs, length) / length),
                  stroke,
                );
              }
            } else {
              canvas.drawLine(previous, point, stroke);
            }
          }
          if (previous == null &&
              (i + 1 == item.values.length || item.values[i + 1] == null)) {
            canvas.drawCircle(point, 2.2, paint);
          }
          previous = point;
        } else {
          final x = center + (j - series.length / 2) * barWidth;
          final zero = y(0);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTRB(
                x,
                math.min(zero, point.dy),
                x + barWidth * .86,
                math.max(zero, point.dy),
              ),
              const Radius.circular(AppSpace.xs),
            ),
            paint,
          );
        }
      }
    }
    for (final label in tickLabels) {
      label.dispose();
    }
  }

  @override
  bool shouldRepaint(covariant _ReportPlot oldDelegate) => true;
}
