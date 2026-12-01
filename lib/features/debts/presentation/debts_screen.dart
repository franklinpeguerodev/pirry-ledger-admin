import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_filter_chip.dart';
import '../../../providers.dart';
import '../../../shared/widgets/refreshable_body.dart';
import '../../../shared/widgets/shell/admin_shell_header.dart';
import '../../branches/presentation/widgets/branch_selector.dart';
import '../../invoices/data/invoice_models.dart';
import 'widgets/debt_list_cards.dart';

enum _DebtFilter {
  all('Todas'),
  pending('Pendientes'),
  settled('Saldadas');

  const _DebtFilter(this.label);

  final String label;

  bool includes(DebtSummary debt) => switch (this) {
    all => true,
    pending => !debt.isSettled,
    settled => debt.isSettled,
  };
}

class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> {
  static const _maxContentWidth = 760.0;

  String? _branchId;
  _DebtFilter _filter = _DebtFilter.all;
  List<DebtSummary>? _debts;
  String? _error;
  bool _loading = true;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load(branchId: null);
  }

  Future<void> _load({required String? branchId}) async {
    final requestId = ++_requestId;
    setState(() {
      if (branchId != _branchId) _debts = null;
      _branchId = branchId;
      _loading = true;
      _error = null;
    });

    try {
      final debts = await ref
          .read(debtsRepositoryProvider)
          .list(branchId: branchId);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _debts = debts;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = error is ApiException
            ? error.message
            : 'No se pudieron cargar las deudas.';
        _loading = false;
      });
    }
  }

  Future<void> _reload() => _load(branchId: _branchId);

  Future<void> _refresh() async {
    ref.invalidate(reportBranchesProvider);
    await Future.wait<void>([
      _reload(),
      waitForRefresh(ref.read(reportBranchesProvider.future)),
    ]);
  }

  Future<void> _openDebt(String invoiceId) async {
    await context.push('/debts/$invoiceId');
    if (mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final branches = ref.watch(reportBranchesProvider);
    final debts = _debts;
    final items = debts?.where(_filter.includes).toList() ?? [];
    final names = {
      for (final branch in branches.valueOrNull ?? []) branch.id: branch.name,
    };
    final error = _error;

    return AdminShellPage(
      title: 'Deudas',
      actions: [
        IconButton.filledTonal(
          tooltip: 'Actualizar deudas',
          onPressed: _loading ? null : _refresh,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.onSurfaceVariant,
            minimumSize: const Size.square(AppSize.touchTarget),
          ),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      body: RefreshableBody(
        onRefresh: _refresh,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final sidePadding = constraints.maxWidth > _maxContentWidth
                ? (constraints.maxWidth - _maxContentWidth) / 2 +
                      AppSpace.screen
                : AppSpace.screen;
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    sidePadding,
                    AppSpace.md,
                    sidePadding,
                    AppSpace.sm,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (debts != null) ...[
                          DebtBalanceCard(debts: debts),
                          const SizedBox(height: AppSpace.md),
                        ],
                        BranchSelector(
                          branches: branches,
                          branchId: _branchId,
                          emptyOptionLabel: 'Todas las sucursales',
                          pill: true,
                          onChanged: (value) {
                            if (value != _branchId) _load(branchId: value);
                          },
                          onRetry: () => ref.invalidate(reportBranchesProvider),
                        ),
                        const SizedBox(height: AppSpace.sm),
                        Wrap(
                          spacing: AppSpace.xs,
                          children: [
                            for (final filter in _DebtFilter.values)
                              AppFilterChip(
                                label: filter.label,
                                selected: _filter == filter,
                                selectedForegroundColor: AppColors.danger,
                                onSelected: (selected) {
                                  if (selected) {
                                    setState(() => _filter = filter);
                                  }
                                },
                              ),
                          ],
                        ),
                        if (_loading)
                          const Padding(
                            padding: EdgeInsets.only(top: AppSpace.xs),
                            child: LinearProgressIndicator(
                              semanticsLabel: 'Cargando deudas',
                            ),
                          ),
                        if (error != null)
                          Semantics(
                            liveRegion: true,
                            child: Column(
                              children: [
                                Text(error),
                                TextButton(
                                  onPressed: debts == null ? _reload : _refresh,
                                  child: const Text('Reintentar'),
                                ),
                              ],
                            ),
                          ),
                        if (debts != null && items.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(AppSpace.lg),
                            child: Text('Sin deudas para estos filtros.'),
                          ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    sidePadding,
                    0,
                    sidePadding,
                    AppSpace.screen,
                  ),
                  sliver: SliverList.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpace.sm),
                    itemBuilder: (context, index) {
                      final debt = items[index];
                      return DebtListCard(
                        debt: debt,
                        branchName: names[debt.branchId] ?? 'Sucursal',
                        onTap: () => _openDebt(debt.invoiceId),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
