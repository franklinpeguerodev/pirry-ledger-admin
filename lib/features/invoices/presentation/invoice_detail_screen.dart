import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoice_models.dart';
import 'package:pirry_ledger_admin/providers.dart';

class InvoiceDetailScreen extends ConsumerStatefulWidget {
  const InvoiceDetailScreen({required this.id, super.key});

  final String id;

  @override
  ConsumerState<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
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
      final inv = await ref.read(invoicesRepositoryProvider).confirmTransfer(widget.id);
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
        content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Nombre del deudor')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Rechazar')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final inv = await ref.read(invoicesRepositoryProvider).rejectTransfer(widget.id, ctrl.text.trim());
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
        content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Monto'), keyboardType: TextInputType.number),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Registrar')),
        ],
      ),
    );
    if (ok != true) return;
    final amount = double.tryParse(ctrl.text.trim()) ?? 0;
    try {
      final inv = await ref.read(invoicesRepositoryProvider).registerDebtPayment(widget.id, amount);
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
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(appBar: AppBar(title: const Text('Factura')), body: const Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(appBar: AppBar(title: const Text('Factura')), body: Center(child: Text(_error!)));
    }
    final inv = _invoice!;
    return Scaffold(
      appBar: AppBar(title: Text('Factura ${inv.id.substring(0, 8)}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Estado: ${inv.state}'),
            Text('Total: \$${inv.total.toStringAsFixed(2)}'),
            Text('Pagado: \$${inv.paidAmount.toStringAsFixed(2)}'),
            Text('Saldo: \$${inv.balance.toStringAsFixed(2)}'),
            if (inv.debtorName != null) Text('Deudor: ${inv.debtorName}'),
            const SizedBox(height: 12),
            const Text('Items:', style: TextStyle(fontWeight: FontWeight.bold)),
            ...inv.items.map((it) => Text('${it.name} x${it.quantity} = \$${it.lineTotal.toStringAsFixed(2)}')),
            const SizedBox(height: 12),
            const Text('Pagos:', style: TextStyle(fontWeight: FontWeight.bold)),
            ...inv.payments.map((p) => Text('${p.method} ${p.status}: \$${p.amount.toStringAsFixed(2)}')),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                if (inv.state == 'PendingVerification') ...[
                  FilledButton(onPressed: _confirm, child: const Text('Confirmar transferencia')),
                  FilledButton(onPressed: _reject, child: const Text('Rechazar transferencia')),
                ],
                if (inv.state == 'InDebt')
                  FilledButton(onPressed: _debtPayment, child: const Text('Registrar abono')),
                if (inv.state == 'Paid' || inv.state == 'InDebt')
                  FilledButton(onPressed: _cancel, child: const Text('Anular')),
                FilledButton(onPressed: _showEdits, child: const Text('Historial de ediciones')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}