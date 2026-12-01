import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_filter_chip.dart';
import '../../../providers.dart';
import '../../../shared/widgets/pagination_controls.dart';
import '../../../shared/widgets/refreshable_body.dart';
import '../../../shared/widgets/shell/admin_shell_header.dart';
import '../../branches/data/branch_models.dart';
import '../data/report_result.dart';
import '../data/reports_repository.dart';
import '../data/sales_dashboard.dart';
import '../data/sales_repository.dart';
import 'report_result_view.dart';
import 'sales_dashboard_view.dart';

const _reportInputRadius = BorderRadius.all(Radius.circular(AppRadius.lg));
const _reportInputBorder = UnderlineInputBorder(
  borderRadius: _reportInputRadius,
  borderSide: BorderSide.none,
);

enum _ReportPeriod {
  currentMonth('Este mes'),
  previousMonth('Mes anterior'),
  month('Elegir mes'),
  year('Este año'),
  custom('');

  const _ReportPeriod(this.label);
  final String label;
}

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
  _ReportPeriod _period = _ReportPeriod.currentMonth;
  late ReportQuery _query;
  late Future<ReportResult> _report;
  SalesDashboard? _dashboard;
  ReportResult? _lastResult;
  int _queryVersion = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().toUtc().subtract(const Duration(hours: 4));
    _range = DateTimeRange(
      start: DateTime(now.year, now.month),
      end: DateTime(now.year, now.month, now.day),
    );
    _load();
  }

  void _load({bool keepResult = false}) {
    if (!keepResult) {
      _lastResult = null;
      _queryVersion++;
    }
    final query = _query = ReportQuery(
      kind: _kind,
      from: _range.start,
      to: _range.end,
      branchIds: List.of(_branchIds),
      productNames: List.of(_products),
      grouping: _grouping,
      offset: _offset,
      limit: _limit,
    );
    final repository = ref.read(reportsRepositoryProvider);
    _report = repository.fetch(query).then((payload) {
      final result = ReportResult.fromJson(query.kind, payload);
      if (identical(query, _query)) _lastResult = result;
      return result;
    });
    _dashboard = query.kind == ReportKind.sales
        ? SalesDashboard.load(
            query: query,
            today: _today,
            repository: repository,
            current: _report,
          )
        : null;
  }

  void _apply(VoidCallback update) {
    setState(() {
      update();
      _offset = 0;
      _load();
    });
  }

  DateTime get _today {
    final now = DateTime.now().toUtc().subtract(const Duration(hours: 4));
    return DateTime(now.year, now.month, now.day);
  }

  void _selectMonth(DateTime month, _ReportPeriod period) {
    final end = DateTime(month.year, month.month + 1, 0);
    _apply(() {
      _period = period;
      _range = DateTimeRange(
        start: DateTime(month.year, month.month),
        end: end.isAfter(_today) ? _today : end,
      );
    });
  }

  void _selectYear() => _apply(() {
    _period = _ReportPeriod.year;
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
    _selectMonth(selected, _ReportPeriod.month);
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
    _apply(() {
      _range = range;
      _period = _ReportPeriod.custom;
    });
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
    setState(() => _load(keepResult: true));
    await Future.wait<void>([
      waitForRefresh(_report),
      if (_dashboard case final dashboard?) waitForRefresh(dashboard.done),
      waitForRefresh(ref.read(reportBranchesProvider.future)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final branches = ref.watch(reportBranchesProvider);
    return AdminShellPage(
      title: 'Pirry Ledger',
      body: RefreshableBody(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(AppSpace.screen),
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              'Reportes',
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    fontSize: AppSpace.xl,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: 'Actualizar reporte',
                          onPressed: _refresh,
                          icon: const Icon(Icons.refresh),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.onSurface,
                            minimumSize: const Size.square(AppSize.touchTarget),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.sm),
                    DropdownButtonFormField<ReportKind>(
                      key: const ValueKey('report-kind'),
                      initialValue: _kind,
                      isExpanded: true,
                      icon: const Icon(
                        Icons.keyboard_arrow_down,
                        color: AppColors.danger,
                      ),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Reporte',
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                        floatingLabelStyle: TextStyle(
                          color: AppColors.onSurfaceVariant,
                        ),
                        filled: true,
                        fillColor: AppColors.surface,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: AppSpace.screen,
                          vertical: AppSpace.md,
                        ),
                        border: _reportInputBorder,
                        enabledBorder: _reportInputBorder,
                        focusedBorder: _reportInputBorder,
                      ),
                      items: [
                        for (final kind in ReportKind.values)
                          DropdownMenuItem(
                            value: kind,
                            child: Text(kind.label),
                          ),
                      ],
                      onChanged: (kind) {
                        if (kind != null) _apply(() => _kind = kind);
                      },
                    ),
                    if (_kind == ReportKind.sales) ...[
                      const SizedBox(height: AppSpace.xs),
                      _periodFilters(),
                    ],
                    if (_kind.hasDates) ...[
                      const SizedBox(height: AppSpace.xs),
                      _filterButton(
                        icon: Icons.date_range_outlined,
                        label:
                            '${reportDate(_range.start)} — ${reportDate(_range.end)}',
                        onPressed: _pickDates,
                      ),
                    ],
                    const SizedBox(height: AppSpace.xs),
                    _scopeFilters(branches),
                    if (_kind == ReportKind.sales || _kind.hasPages) ...[
                      const SizedBox(height: AppSpace.xs),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: _pickReportOptions,
                          icon: const Icon(Icons.tune),
                          label: Text(
                            _kind == ReportKind.sales
                                ? 'Agrupar ventas'
                                : 'Registros por página',
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      _kind.description,
                      style: const TextStyle(color: AppColors.onSurfaceVariant),
                    ),
                    const SizedBox(height: AppSpace.md),
                    _reportContent(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _periodFilters() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final (index, period) in _ReportPeriod.values.take(4).indexed)
          Padding(
            padding: EdgeInsetsDirectional.only(
              start: index == 0 ? 0 : AppSpace.xs,
            ),
            child: AppFilterChip(
              label: period.label,
              selected: _period == period,
              selectedForegroundColor: AppColors.onSurface,
              selectedBackgroundColor: AppColors.brandPanel,
              onSelected: (_) => switch (period) {
                _ReportPeriod.currentMonth => _selectMonth(_today, period),
                _ReportPeriod.previousMonth => _selectMonth(
                  DateTime(_today.year, _today.month - 1),
                  period,
                ),
                _ReportPeriod.month => _pickMonth(),
                _ReportPeriod.year => _selectYear(),
                _ReportPeriod.custom => null,
              },
            ),
          ),
      ],
    ),
  );

  Widget _scopeFilters(AsyncValue<List<Branch>> branches) {
    final branchFilter = branches.when(
      data: (items) => _filterButton(
        icon: Icons.store_outlined,
        label: _branchIds.isEmpty
            ? 'Todas las sucursales'
            : items
                  .where((branch) => _branchIds.contains(branch.id))
                  .map((branch) => branch.name)
                  .join(', '),
        onPressed: () => _pickBranches(items),
      ),
      loading: () => const Center(
        child: LinearProgressIndicator(semanticsLabel: 'Cargando sucursales'),
      ),
      error: (error, stack) => TextButton(
        onPressed: () => ref.invalidate(reportBranchesProvider),
        child: const Text('Reintentar carga de sucursales'),
      ),
    );
    if (!_kind.hasProducts) return branchFilter;
    final productFilter = _filterButton(
      icon: Icons.filter_list,
      label: _products.isEmpty ? 'Todos los productos' : _products.join(', '),
      onPressed: _pickProducts,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(AppType.bodySize);
        if (constraints.maxWidth < 320 * scale / AppType.bodySize) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              branchFilter,
              const SizedBox(height: AppSpace.xs),
              productFilter,
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: branchFilter),
              const SizedBox(width: AppSpace.xs),
              Expanded(child: productFilter),
            ],
          ),
        );
      },
    );
  }

  Widget _filterButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) => FilledButton.tonalIcon(
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.danger,
      minimumSize: const Size(AppSize.touchTarget, AppSize.touchTarget),
      shape: const StadiumBorder(),
      iconSize: AppSpace.md,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.xs,
        vertical: AppSpace.xs,
      ),
    ),
    icon: Icon(icon),
    label: Text(label, textAlign: TextAlign.center),
    onPressed: onPressed,
  );

  Future<void> _pickReportOptions() async {
    final sales = _kind == ReportKind.sales;
    final options = sales
        ? const [('Day', 'Día'), ('Week', 'Semana'), ('Month', 'Mes')]
        : const [('25', '25'), ('50', '50'), ('100', '100')];
    final selected = sales ? _grouping : '$_limit';
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            0,
            AppSpace.screen,
            AppSpace.screen,
          ),
          children: [
            Text(
              sales ? 'Agrupar ventas' : 'Registros por página',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final (value, label) in options)
              ListTile(
                selected: value == selected,
                title: Text(label),
                trailing: value == selected ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, value),
              ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null || choice == selected) return;
    _apply(() {
      if (sales) {
        _grouping = choice;
      } else {
        _limit = int.parse(choice);
      }
    });
  }

  Widget _reportContent() => FutureBuilder<ReportResult>(
    key: ValueKey(_queryVersion),
    future: _report,
    builder: (context, snapshot) {
      final waiting = snapshot.connectionState != ConnectionState.done;
      final result = snapshot.data ?? _lastResult;
      if (waiting && result == null && _dashboard == null) {
        return const Padding(
          padding: EdgeInsets.all(AppSpace.lg),
          child: Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Cargando reporte',
            ),
          ),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (waiting)
            LinearProgressIndicator(
              semanticsLabel: result == null
                  ? 'Cargando reporte'
                  : 'Actualizando reporte',
            ),
          if (snapshot.hasError)
            Semantics(
              liveRegion: true,
              child: Column(
                children: [
                  Text(
                    snapshot.error is ApiException
                        ? (snapshot.error! as ApiException).message
                        : 'No se pudo cargar el reporte.',
                  ),
                  TextButton(
                    onPressed: _refresh,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          if (_dashboard case final dashboard?)
            SalesDashboardView(
              query: _query,
              result: result,
              dashboard: dashboard,
              onRetry: _refresh,
            )
          else if (result != null) ...[
            ReportResultView(result: result),
            if (_kind.hasPages) ...[
              if (result.details.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(AppSpace.md),
                  child: Text('Sin registros en esta página.'),
                ),
              const SizedBox(height: AppSpace.sm),
              PaginationControls(
                pageText:
                    'Página ${result.offset ~/ result.limit + 1} · ${result.totalCount} registros',
                onPrevious: waiting || result.offset == 0
                    ? null
                    : () => _changePage(
                        (result.offset - result.limit).clamp(0, result.offset),
                      ),
                onNext: waiting || !result.hasNext
                    ? null
                    : () => _changePage(result.offset + result.limit),
              ),
            ],
          ],
        ],
      );
    },
  );

  void _changePage(int offset) => setState(() {
    _offset = offset;
    _load();
  });
}
