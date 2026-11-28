import '../../../shared/widgets/refreshable_body.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';

import '../../../providers.dart';
import '../../branches/data/branch_models.dart';
import '../data/sales_repository.dart';
import '../data/reports_repository.dart';
import '../data/report_result.dart';
import 'report_result_view.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  late DateTimeRange _range;
  ReportKind _kind = ReportKind.sales;
  List<String> _branchIds = [];
  List<String> _products = [];
  String _grouping = 'Day';
  int _offset = 0;
  int _limit = 50;
  late Future<ReportResult> _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().toUtc().subtract(const Duration(hours: 4));
    _range = DateTimeRange(
      start: DateTime(now.year, now.month),
      end: DateTime(now.year, now.month, now.day),
    );
    _report = _fetch();
  }

  Future<ReportResult> _fetch() async {
    final query = ReportQuery(
      kind: _kind,
      from: _range.start,
      to: _range.end,
      branchIds: List.of(_branchIds),
      productNames: List.of(_products),
      grouping: _grouping,
      offset: _offset,
      limit: _limit,
    );
    final data = await ref.read(reportsRepositoryProvider).fetch(query);
    return ReportResult.fromJson(query.kind, data);
  }

  void _apply(VoidCallback update) {
    setState(() {
      update();
      _offset = 0;
      _report = _fetch();
    });
  }

  DateTime get _today {
    final now = DateTime.now().toUtc().subtract(const Duration(hours: 4));
    return DateTime(now.year, now.month, now.day);
  }

  void _selectMonth(DateTime month) {
    final end = DateTime(month.year, month.month + 1, 0);
    _apply(() {
      _range = DateTimeRange(
        start: DateTime(month.year, month.month),
        end: end.isAfter(_today) ? _today : end,
      );
    });
  }

  void _selectYear() => _apply(() {
    _range = DateTimeRange(start: DateTime(_today.year), end: _today);
  });

  Future<void> _pickMonth() async {
    const months = [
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
    var year = _range.start.year;
    var month = _range.start.month;
    final selected = await showDialog<DateTime>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Elegir mes'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: year,
                  decoration: const InputDecoration(labelText: 'Año'),
                  items: [
                    for (var value = _today.year; value >= 1900; value--)
                      DropdownMenuItem(value: value, child: Text('$value')),
                  ],
                  onChanged: (value) => update(() {
                    year = value!;
                    if (year == _today.year && month > _today.month) {
                      month = _today.month;
                    }
                  }),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  key: ValueKey(year),
                  initialValue: month,
                  decoration: const InputDecoration(labelText: 'Mes'),
                  items: [
                    for (
                      var value = 1;
                      value <= (year == _today.year ? _today.month : 12);
                      value++
                    )
                      DropdownMenuItem(
                        value: value,
                        child: Text(months[value - 1]),
                      ),
                  ],
                  onChanged: (value) => update(() => month = value!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, DateTime(year, month)),
              child: const Text('Aplicar'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || selected == null) return;
    _selectMonth(selected);
  }

  Future<void> _pickDates() async {
    final now = DateTime.now().toUtc().subtract(const Duration(hours: 4));
    final range = await showDateRangePicker(
      context: context,
      initialDateRange: _range,
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year, now.month, now.day),
      helpText: 'Seleccionar período',
      saveText: 'Aplicar',
      cancelText: 'Cancelar',
      confirmText: 'Aplicar',
      fieldStartLabelText: 'Desde',
      fieldEndLabelText: 'Hasta',
    );
    if (!mounted || range == null) return;
    _apply(() => _range = range);
  }

  Future<void> _pickBranches(List<Branch> branches) async {
    final selected = _branchIds.toSet();
    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Sucursales'),
          content: SizedBox(
            width: 400,
            child: ListView(
              shrinkWrap: true,
              children: [
                CheckboxListTile(
                  title: const Text('Todas las sucursales'),
                  value: selected.isEmpty,
                  onChanged: (_) => update(selected.clear),
                ),
                for (final branch in branches.where((branch) => !branch.isAll))
                  CheckboxListTile(
                    title: Text(branch.name),
                    value: selected.contains(branch.id),
                    onChanged: (checked) => update(() {
                      if (checked == true) {
                        selected.add(branch.id);
                      } else {
                        selected.remove(branch.id);
                      }
                    }),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, selected.toList()),
              child: const Text('Aplicar'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || result == null) return;
    _apply(() => _branchIds = result);
  }

  Future<void> _pickProducts() async {
    final form = GlobalKey<FormState>();
    var input = _products.join('\n');
    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Productos históricos'),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: TextFormField(
              initialValue: input,
              minLines: 3,
              maxLines: 8,
              decoration: const InputDecoration(
                labelText: 'Un nombre exacto por línea',
                helperText: 'Respeta mayúsculas. Vacío incluye todos.',
                helperMaxLines: 2,
              ),
              onChanged: (value) => input = value,
              validator: (value) =>
                  (value ?? '')
                      .split('\n')
                      .any((line) => line.trim().length > 120)
                  ? 'Cada nombre admite hasta 120 caracteres.'
                  : null,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (!form.currentState!.validate()) return;
              Navigator.pop(
                context,
                input
                    .split('\n')
                    .map((line) => line.trim())
                    .where((line) => line.isNotEmpty)
                    .toSet()
                    .toList(),
              );
            },
            child: const Text('Aplicar'),
          ),
        ],
      ),
    );
    if (!mounted || result == null) return;
    _apply(() => _products = result);
  }

  Future<void> _refresh() async {
    ref.invalidate(reportBranchesProvider);
    setState(() {
      _report = _fetch();
    });
    await Future.wait<void>([
      waitForRefresh(_report),
      waitForRefresh(ref.read(reportBranchesProvider.future)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final branches = ref.watch(reportBranchesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reportes'),
        actions: [
          IconButton(
            tooltip: 'Actualizar reporte',
            onPressed: () => setState(() {
              _report = _fetch();
            }),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshableBody(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<ReportKind>(
              key: const ValueKey('report-kind'),
              initialValue: _kind,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Reporte'),
              items: [
                for (final kind in ReportKind.values)
                  DropdownMenuItem(value: kind, child: Text(kind.label)),
              ],
              onChanged: (kind) {
                if (kind != null) _apply(() => _kind = kind);
              },
            ),
            const SizedBox(height: 12),
            Text(_kind.description),
            if (_kind == ReportKind.sales) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Este mes'),
                    onPressed: () => _selectMonth(_today),
                  ),
                  ActionChip(
                    label: const Text('Mes anterior'),
                    onPressed: () =>
                        _selectMonth(DateTime(_today.year, _today.month - 1)),
                  ),
                  ActionChip(
                    label: const Text('Elegir mes'),
                    onPressed: _pickMonth,
                  ),
                  ActionChip(
                    label: const Text('Este año'),
                    onPressed: _selectYear,
                  ),
                ],
              ),
            ],
            if (_kind.hasDates) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickDates,
                icon: const Icon(Icons.date_range_outlined),
                label: Text(
                  '${reportDate(_range.start)} — ${reportDate(_range.end)}',
                ),
              ),
            ],
            const SizedBox(height: 12),
            branches.when(
              data: (items) => OutlinedButton.icon(
                onPressed: () => _pickBranches(items),
                icon: const Icon(Icons.store_outlined),
                label: Text(
                  _branchIds.isEmpty
                      ? 'Todas las sucursales'
                      : items
                            .where((branch) => _branchIds.contains(branch.id))
                            .map((branch) => branch.name)
                            .join(', '),
                ),
              ),
              loading: () => const LinearProgressIndicator(
                semanticsLabel: 'Cargando sucursales',
              ),
              error: (error, stack) => TextButton(
                onPressed: () => ref.invalidate(reportBranchesProvider),
                child: const Text('Reintentar carga de sucursales'),
              ),
            ),
            if (_kind == ReportKind.sales) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _grouping,
                decoration: const InputDecoration(labelText: 'Agrupar ventas'),
                items: const [
                  DropdownMenuItem(value: 'Day', child: Text('Día')),
                  DropdownMenuItem(value: 'Week', child: Text('Semana')),
                  DropdownMenuItem(value: 'Month', child: Text('Mes')),
                ],
                onChanged: (value) {
                  if (value != null) _apply(() => _grouping = value);
                },
              ),
            ],
            if (_kind.hasProducts) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickProducts,
                icon: const Icon(Icons.filter_list),
                label: Text(
                  _products.isEmpty
                      ? 'Todos los productos'
                      : _products.join(', '),
                ),
              ),
            ],
            if (_kind.hasPages) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _limit,
                decoration: const InputDecoration(
                  labelText: 'Registros por página',
                ),
                items: [
                  for (final limit in [25, 50, 100])
                    DropdownMenuItem(value: limit, child: Text('$limit')),
                ],
                onChanged: (value) {
                  if (value != null) _apply(() => _limit = value);
                },
              ),
            ],
            const SizedBox(height: 20),
            FutureBuilder<ReportResult>(
              future: _report,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: 'Cargando reporte',
                      ),
                    ),
                  );
                }
                if (snapshot.hasError) {
                  final error = snapshot.error;
                  return Column(
                    children: [
                      Text(
                        error is ApiException
                            ? error.message
                            : 'No se pudo cargar el reporte.',
                      ),
                      TextButton(
                        onPressed: () => setState(() {
                          _report = _fetch();
                        }),
                        child: const Text('Reintentar'),
                      ),
                    ],
                  );
                }
                final result = snapshot.requireData;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ReportResultView(result: result),
                    if (_kind.hasPages) ...[
                      if (result.details.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('Sin registros en esta página.'),
                        ),
                      const SizedBox(height: 12),
                      Text(
                        'Página ${result.offset ~/ result.limit + 1} · ${result.totalCount} registros',
                      ),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: result.offset == 0
                                ? null
                                : () => setState(() {
                                    _offset = (result.offset - result.limit)
                                        .clamp(0, result.offset);
                                    _report = _fetch();
                                  }),
                            child: const Text('Anterior'),
                          ),
                          TextButton(
                            onPressed: !result.hasNext
                                ? null
                                : () => setState(() {
                                    _offset = result.offset + result.limit;
                                    _report = _fetch();
                                  }),
                            child: const Text('Siguiente'),
                          ),
                        ],
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
