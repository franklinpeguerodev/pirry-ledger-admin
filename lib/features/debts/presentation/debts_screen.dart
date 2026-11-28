import '../../../shared/widgets/refreshable_body.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';

import '../../../providers.dart';
import '../../../shared/widgets/sales_card.dart';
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Deudas'),
        actions: [
          IconButton(
            tooltip: 'Actualizar deudas',
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshableBody(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            branches.when(
              data: (items) => DropdownButtonFormField<String>(
                initialValue: _branchId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Sucursal'),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Todas las sucursales'),
                  ),
                  for (final branch in items.where((branch) => !branch.isAll))
                    DropdownMenuItem(
                      value: branch.id,
                      child: Text(branch.name),
                    ),
                ],
                onChanged: (value) => setState(() {
                  _branchId = value;
                  _debts = _fetch();
                }),
              ),
              loading: () => const LinearProgressIndicator(),
              error: (error, stack) => TextButton(
                onPressed: () => ref.invalidate(reportBranchesProvider),
                child: const Text('Reintentar carga de sucursales'),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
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
                    padding: EdgeInsets.all(24),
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
                      Card(
                        child: ListTile(
                          title: Text(debt.debtorName ?? 'Deuda'),
                          subtitle: Text(
                            '${names[debt.branchId] ?? 'Sucursal'} · ${debt.isSettled ? 'Saldada' : 'Pendiente'}'
                            '${debt.hasPendingTransfer ? ' · Transferencia pendiente' : ''}',
                          ),
                          trailing: Text(
                            formatReportMoney(debt.outstandingAmount),
                          ),
                          onTap: () async {
                            await context.push('/debts/${debt.invoiceId}');
                            if (mounted) _reload();
                          },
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
