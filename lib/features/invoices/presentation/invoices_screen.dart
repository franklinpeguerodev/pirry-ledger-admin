import '../../../core/theme/app_formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_filter_chip.dart';
import '../../../core/widgets/app_primary_button.dart';
import '../../../core/widgets/hero_metric_card.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../shared/widgets/refreshable_body.dart';
import '../../../shared/widgets/shell/admin_shell_header.dart';

import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:intl/intl.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoice_models.dart';
import 'package:pirry_ledger_admin/providers.dart';

import 'invoice_status.dart';

class InvoicesScreen extends ConsumerStatefulWidget {
  const InvoicesScreen({super.key, this.businessDayId, this.branchId});
  final String? businessDayId;
  final String? branchId;

  @override
  ConsumerState<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends ConsumerState<InvoicesScreen> {
  List<Invoice> _invoices = const [];
  bool _loading = true;
  InvoiceStatus _filter = InvoiceStatus.all;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  int _loadVersion = 0;
  Future<void> _load() async {
    if (!mounted) return;
    final requestVersion = ++_loadVersion;
    setState(() {
      _loading = _invoices.isEmpty;
      _error = null;
    });
    try {
      final list = await ref.read(invoicesRepositoryProvider).list();
      if (!mounted || requestVersion != _loadVersion) return;
      setState(() {
        _invoices = list
            .where(
              (invoice) =>
                  (widget.businessDayId == null ||
                      invoice.businessDayId == widget.businessDayId) &&
                  (widget.branchId == null ||
                      invoice.branchId == widget.branchId),
            )
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted || requestVersion != _loadVersion) return;
      setState(() {
        _error = e is ApiException ? e.message : 'No se pudo cargar.';
        _loading = false;
      });
    }
  }

  Future<void> _refresh() async {
    if (widget.businessDayId != null) {
      await _load();
      return;
    }
    await Future.wait<void>([
      _load(),
      waitForRefresh(ref.refresh(_monthlyDebt(widget.branchId).future)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final visible = _invoices
        .where(
          (invoice) =>
              _filter == InvoiceStatus.all || _filter.state == invoice.state,
        )
        .toList(growable: false);
    final isDay = widget.businessDayId != null;
    final title = isDay ? 'Facturas de la jornada' : 'Facturas';
    final debt = isDay ? null : ref.watch(_monthlyDebt(widget.branchId));
    return AdminShellPage(
      title: title,
      body: Theme(
        data: pirryDesignTheme,
        child: Material(
          color: AppColors.background,
          child: RefreshableBody(
            onRefresh: _refresh,
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.screen,
                    AppSpace.screen,
                    AppSpace.screen,
                    AppSpace.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (debt != null) ...[
                          const SizedBox(height: AppSpace.md),
                          _DebtSummaryCard(
                            debt: debt,
                            retry: () =>
                                ref.invalidate(_monthlyDebt(widget.branchId)),
                          ),
                        ],
                        const SizedBox(height: AppSpace.sm),
                        _InvoiceFilters(
                          selected: _filter,
                          onSelected: (filter) =>
                              setState(() => _filter = filter),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: AppSpace.sm),
                          Text(_error!),
                          AppPrimaryButton(
                            label: 'Reintentar',
                            onPressed: _refresh,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (_loading)
                  const SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: AppSpace.screen),
                    sliver: SliverToBoxAdapter(child: _InvoiceSkeleton()),
                  )
                else if (visible.isEmpty && _error == null)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text(
                        _filter == InvoiceStatus.all
                            ? 'Sin facturas.'
                            : 'Sin facturas para este estado.',
                      ),
                    ),
                  )
                else if (visible.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.screen,
                      0,
                      AppSpace.screen,
                      AppSpace.xl,
                    ),
                    sliver: SliverList.separated(
                      itemCount: visible.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpace.sm),
                      itemBuilder: (context, index) => _InvoiceCard(
                        invoice: visible[index],
                        onTap: () async {
                          await context.push('/invoices/${visible[index].id}');
                          if (mounted) await _refresh();
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final _monthlyDebt = FutureProvider.autoDispose.family<_MonthlyDebt, String?>((
  ref,
  branchId,
) async {
  final report = ref.watch(reportsRepositoryProvider);
  final now = DateTime.now().toUtc().subtract(const Duration(hours: 4));
  final from = DateTime.utc(now.year, now.month);
  final to = DateTime.utc(now.year, now.month, now.day);
  final summary = await report.pendingDebtSummary(
    from: from,
    to: to,
    branchId: branchId,
  );
  return (
    from: from,
    to: to,
    outstanding: summary.outstanding,
    count: summary.count,
  );
});

typedef _MonthlyDebt = ({
  DateTime from,
  DateTime to,
  num outstanding,
  int count,
});

class _InvoiceFilters extends StatelessWidget {
  const _InvoiceFilters({required this.selected, required this.onSelected});
  final InvoiceStatus selected;
  final ValueChanged<InvoiceStatus> onSelected;

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: AppSpace.xs,
        children: [
          for (final filter in InvoiceStatus.values)
            AppFilterChip(
              label: filter.filterLabel,
              selected: filter == selected,
              onSelected: (_) => onSelected(filter),
            ),
        ],
      ),
    ),
  );
}

class _DebtSummaryCard extends StatelessWidget {
  const _DebtSummaryCard({required this.debt, required this.retry});
  final AsyncValue<_MonthlyDebt> debt;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) {
    final summary = debt.valueOrNull;
    final theme = Theme.of(context);
    return HeroMetricCard(
      title: 'Deuda pendiente del mes',
      amount: summary == null ? null : formatMoney(summary.outstanding),
      details: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (summary != null)
            Text(
              '${_reportDate.format(summary.from)} — ${_reportDate.format(summary.to)}'
              '\nJornadas cerradas · ${summary.count} ${summary.count == 1 ? 'factura con deuda' : 'facturas con deuda'}',
              style: theme.textTheme.bodyMedium,
            ),
          if (debt.isLoading)
            Semantics(
              liveRegion: true,
              label: 'Consultando la deuda del mes',
              child: _skeleton(
                context,
                const Bone.text(words: 2),
                onAccent: true,
              ),
            ),
          if (debt.hasError && !debt.isLoading) ...[
            const Text('Saldo del reporte no disponible.'),
            TextButton(
              onPressed: retry,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.onSurface,
                minimumSize: const Size.fromHeight(AppSize.touchTarget),
              ),
              child: const Text('Reintentar saldo'),
            ),
          ],
        ],
      ),
    );
  }
}

final _reportDate = DateFormat('dd/MM/yyyy');

Widget _skeleton(BuildContext context, Widget child, {bool onAccent = false}) =>
    ExcludeSemantics(
      child: Skeletonizer.zone(
        effect: MediaQuery.disableAnimationsOf(context)
            ? SolidColorEffect(
                color: onAccent
                    ? AppColors.brandPanelControl
                    : AppColors.surfaceHighest,
              )
            : ShimmerEffect(
                baseColor: onAccent
                    ? AppColors.brandPanel
                    : AppColors.surfaceHigh,
                highlightColor: onAccent
                    ? AppColors.brandPanelControl
                    : AppColors.surfaceHighest,
              ),
        child: child,
      ),
    );

class _InvoiceSkeleton extends StatelessWidget {
  const _InvoiceSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Cargando facturas',
    liveRegion: true,
    child: _skeleton(
      context,
      Column(
        spacing: AppSpace.sm,
        children: [
          for (var index = 0; index < 3; index++)
            const AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.xs,
                children: [
                  Bone.text(words: 2),
                  Bone.text(words: 3),
                  Bone.text(words: 2),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

@Preview(name: 'Tarjeta de factura', size: Size(360, 220))
Widget invoiceCardPreview() => MaterialApp(
  theme: pirryDesignTheme,
  home: Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(AppSpace.screen),
      child: _InvoiceCard(
        invoice: Invoice(
          id: 'preview',
          state: 'InDebt',
          isDelivery: false,
          branchId: 'preview',
          branchName: 'Sucursal Centro',
          branchAddress: '',
          issuedAtUtc: DateTime.utc(2026, 4, 21, 14),
          total: 1250,
          paidAmount: 500,
          balance: 750,
          items: const [],
          payments: const [],
        ),
      ),
    ),
  ),
);

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({required this.invoice, this.onTap});
  final Invoice invoice;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final issuedAt = invoice.issuedAtUtc.toLocal();
    final status = InvoiceStatus.fromState(invoice.state);
    final date = _reportDate.format(issuedAt);
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(issuedAt));
    final caption = text.bodySmall?.copyWith(color: AppColors.onSurfaceVariant);
    return AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.sm,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: AppColors.surfaceHighest,
                    foregroundColor: AppColors.primary,
                    child: Icon(Icons.description_outlined, size: AppSize.icon),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpace.xxs,
                      children: [
                        Text(
                          invoice.branchName.isEmpty
                              ? 'Factura'
                              : invoice.branchName,
                          style: text.titleMedium,
                        ),
                        Text('$date · $time', style: caption),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.onSurfaceVariant,
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: StatusChip(
                  label: status?.label ?? 'Estado no disponible',
                  tone: status?.tone ?? AppStatusTone.info,
                ),
              ),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: AppSpace.md,
                runSpacing: AppSpace.xs,
                children: [
                  for (final (label, amount) in [
                    ('Total', invoice.total),
                    ('Saldo', invoice.balance),
                  ])
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      spacing: AppSpace.xxs,
                      children: [
                        Text(label, style: caption),
                        Text(
                          formatMoney(amount),
                          textAlign: TextAlign.end,
                          style: text.titleLarge?.copyWith(
                            color: label == 'Saldo' && amount > 0
                                ? AppColors.danger
                                : AppColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
