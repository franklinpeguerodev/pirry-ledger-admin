import '../../../shared/widgets/refreshable_body.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';

import '../../../providers.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../core/theme/app_formatters.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/shell/admin_shell_header.dart';
import '../../branches/presentation/widgets/branch_selector.dart';
import '../../invoices/data/invoice_models.dart';

class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});
  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> {
  String? _branchId;
  String _status = 'all';
  late Future<List<DebtSummary>> _debts;
  @override
  void initState() {
    super.initState();
    _debts = _fetch();
  }

  Future<List<DebtSummary>> _fetch() =>
      ref.read(debtsRepositoryProvider).list(branchId: _branchId);
  void _reload() => setState(() {
    _debts = _fetch();
  });

  Future<void> _refresh() async {
    ref.invalidate(reportBranchesProvider);
    _reload();
    await Future.wait<void>([
      waitForRefresh(_debts),
      waitForRefresh(ref.read(reportBranchesProvider.future)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final branches = ref.watch(reportBranchesProvider);
    return AdminShellPage(
      title: 'Deudas',
      actions: [
        IconButton(
          tooltip: 'Actualizar deudas',
          onPressed: _reload,
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: RefreshableBody(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            BranchSelector(
              branches: branches,
              branchId: _branchId,
              emptyOptionLabel: 'Todas las sucursales',
              onChanged: (value) => setState(() {
                _branchId = value;
                _debts = _fetch();
              }),
              onRetry: () => ref.invalidate(reportBranchesProvider),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Estado de deuda'),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('Todas')),
                DropdownMenuItem(value: 'pending', child: Text('Pendientes')),
                DropdownMenuItem(value: 'settled', child: Text('Saldadas')),
              ],
              onChanged: (value) => setState(() => _status = value!),
            ),
            const SizedBox(height: 16),
            FutureBuilder<List<DebtSummary>>(
              future: _debts,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  final error = snapshot.error;
                  return Column(
                    children: [
                      Text(
                        error is ApiException
                            ? error.message
                            : 'No se pudieron cargar las deudas.',
                      ),
                      TextButton(
                        onPressed: _reload,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  );
                }
                final items = snapshot.requireData
                    .where(
                      (debt) =>
                          _status == 'all' ||
                          (_status == 'settled'
                              ? debt.isSettled
                              : !debt.isSettled),
                    )
                    .toList();
                if (items.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(AppSpace.lg),
                    child: Text('Sin deudas para estos filtros.'),
                  );
                }
                final names = {
                  for (final branch in branches.valueOrNull ?? [])
                    branch.id: branch.name,
                };
                return Column(
                  children: [
                    for (final debt in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.sm),
                        child: AppCard(
                          padding: const EdgeInsets.all(AppSpace.md),
                          child: InkWell(
                            borderRadius: const BorderRadius.all(
                              Radius.circular(AppRadius.md),
                            ),
                            onTap: () async {
                              await context.push('/debts/${debt.invoiceId}');
                              if (mounted) _reload();
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  debt.debtorName ?? 'Deuda',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: AppSpace.xs),
                                Text(
                                  formatMoney(debt.outstandingAmount),
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: AppSpace.sm),
                                Wrap(
                                  spacing: AppSpace.xs,
                                  runSpacing: AppSpace.xs,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(names[debt.branchId] ?? 'Sucursal'),
                                    StatusChip(
                                      label: debt.isSettled
                                          ? 'Saldada'
                                          : 'Pendiente',
                                      tone: debt.isSettled
                                          ? AppStatusTone.success
                                          : AppStatusTone.warning,
                                    ),
                                    if (debt.hasPendingTransfer)
                                      const StatusChip(
                                        label: 'Transferencia pendiente',
                                        tone: AppStatusTone.info,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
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
