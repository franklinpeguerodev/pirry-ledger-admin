import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoice_models.dart';
import 'package:pirry_ledger_admin/providers.dart';

class InvoiceDetailScreen extends ConsumerStatefulWidget {
  const InvoiceDetailScreen({required this.id, super.key});

  final String id;

  @override
  ConsumerState<InvoiceDetailScreen> createState() =>
      _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends ConsumerState<InvoiceDetailScreen> {
  Invoice? _invoice;
  List<InvoiceEdit> _edits = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final inv = await ref.read(invoicesRepositoryProvider).get(widget.id);
      final edits = await ref.read(invoicesRepositoryProvider).edits(widget.id);
      if (!mounted) return;
      setState(() {
        _invoice = inv;
        _edits = edits;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is ApiException ? e.message : 'No se pudo cargar.';
        _loading = false;
      });
    }
  }

  Future<void> _confirm() async {
    try {
      final inv = await ref
          .read(invoicesRepositoryProvider)
          .confirmTransfer(widget.id);
      if (!mounted) return;
      setState(() => _invoice = inv);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    }
  }

  Future<void> _reject() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rechazar transferencia'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Nombre del deudor'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Rechazar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final inv = await ref
          .read(invoicesRepositoryProvider)
          .rejectTransfer(widget.id, ctrl.text.trim());
      if (!mounted) return;
      setState(() => _invoice = inv);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    }
  }

  Future<void> _debtPayment() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Abono de deuda'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Monto'),
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Registrar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final amount = double.tryParse(ctrl.text.trim()) ?? 0;
    try {
      final inv = await ref
          .read(invoicesRepositoryProvider)
          .registerDebtPayment(widget.id, amount);
      if (!mounted) return;
      setState(() => _invoice = inv);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    }
  }

  Future<void> _cancel() async {
    try {
      final inv = await ref.read(invoicesRepositoryProvider).cancel(widget.id);
      if (!mounted) return;
      setState(() => _invoice = inv);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    }
  }

  void _showEdits() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Historial de ediciones'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _edits.length,
            itemBuilder: (ctx, i) {
              final e = _edits[i];
              return ListTile(
                title: Text(e.editedAtUtc.toLocal().toString()),
                subtitle: Text('Items: ${e.itemCount}'),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Factura')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Factura')),
        body: Center(child: Text(_error!)),
      );
    }
    final inv = _invoice!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final amountStyle = theme.textTheme.bodyMedium?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
      fontWeight: FontWeight.w700,
    );
    return Scaffold(
      appBar: AppBar(title: Text('Factura ${inv.id.substring(0, 8)}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              margin: EdgeInsets.zero,
              color: colors.surfaceContainerHigh,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total de la factura',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '\$${inv.total.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: colors.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 20,
                      runSpacing: 8,
                      children: [
                        Text(
                          'Pagado: \$${inv.paidAmount.toStringAsFixed(2)}',
                          style: amountStyle,
                        ),
                        Text(
                          'Saldo: \$${inv.balance.toStringAsFixed(2)}',
                          style: amountStyle,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(
                avatar: const Icon(Icons.receipt_long_outlined),
                label: Text(inv.state),
              ),
            ),
            if (inv.debtorName != null) Text('Deudor: ${inv.debtorName}'),
            const SizedBox(height: 16),
            Text('Productos', style: Theme.of(context).textTheme.titleMedium),
            for (final item in inv.items)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.lunch_dining_outlined),
                  title: Text(item.name),
                  subtitle: Text('Cantidad: ${item.quantity}'),
                  trailing: Text(
                    '\$${item.lineTotal.toStringAsFixed(2)}',
                    style: amountStyle,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Text('Pagos', style: Theme.of(context).textTheme.titleMedium),
            if (inv.payments.isEmpty) const Text('Sin pagos registrados.'),
            for (final payment in inv.payments)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: Text(payment.method),
                  subtitle: Text(payment.status),
                  trailing: Text(
                    '\$${payment.amount.toStringAsFixed(2)}',
                    style: amountStyle,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (inv.state == 'PendingVerification') ...[
                  FilledButton(
                    onPressed: _confirm,
                    child: const Text('Confirmar transferencia'),
                  ),
                  OutlinedButton(
                    onPressed: _reject,
                    child: const Text('Rechazar transferencia'),
                  ),
                ],
                if (inv.state == 'InDebt')
                  FilledButton(
                    onPressed: _debtPayment,
                    child: const Text('Registrar abono'),
                  ),
                if (inv.state == 'Paid' || inv.state == 'InDebt')
                  OutlinedButton(
                    onPressed: _cancel,
                    child: const Text('Anular'),
                  ),
                TextButton(
                  onPressed: _showEdits,
                  child: const Text('Historial de ediciones'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
