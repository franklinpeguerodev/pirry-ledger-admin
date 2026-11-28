import '../../notifications/notification_providers.dart';
import '../../../shared/widgets/refreshable_body.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoice_models.dart';
import 'package:pirry_ledger_admin/providers.dart';

import 'invoice_action_dialog.dart';
import 'payment_record_card.dart';
import '../../../shared/widgets/user_reference.dart';
import '../../notifications/presentation/notification_format.dart';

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
  bool _confirming = false;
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
      _loading = _invoice == null;
      _error = null;
    });
    try {
      final inv = await ref.read(invoicesRepositoryProvider).get(widget.id);
      final edits = await ref.read(invoicesRepositoryProvider).edits(widget.id);
      if (!mounted || requestVersion != _loadVersion) return;
      setState(() {
        _invoice = inv;
        _edits = edits;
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

  Future<void> _confirm() async {
    if (_confirming) return;
    setState(() => _confirming = true);
    try {
      final inv = await ref
          .read(invoicesRepositoryProvider)
          .confirmTransfer(widget.id);
      if (!mounted) return;
      setState(() => _invoice = inv);
      ref.invalidate(openSalesProvider);
      ref.invalidate(notificationInboxProvider);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'Error.')),
      );
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  Future<void> _reject() => _openAction(isPayment: false);

  Future<void> _debtPayment() => _openAction(isPayment: true);

  Future<void> _openAction({required bool isPayment}) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => InvoiceActionDialog(
        repository: ref.read(invoicesRepositoryProvider),
        invoiceId: widget.id,
        isPayment: isPayment,
      ),
    );
    if (!mounted || saved != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isPayment ? 'Abono registrado.' : 'Transferencia rechazada.',
        ),
      ),
    );
    ref.invalidate(openSalesProvider);
    ref.invalidate(notificationInboxProvider);
    await _load();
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
          height: _edits.isEmpty
              ? null
              : MediaQuery.sizeOf(context).height * .45,
          child: _edits.isEmpty
              ? const Text('Sin ediciones registradas.')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: _edits.length,
                  itemBuilder: (ctx, i) {
                    final e = _edits[i];
                    return ListTile(
                      leading: const Icon(Icons.edit_note_rounded),
                      title: Text(notificationDate(e.editedAtUtc)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UserReference(
                            label: 'Editada por',
                            userId: e.editedByUserId,
                          ),
                          Text('Productos: ${e.itemCount}'),
                        ],
                      ),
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
        body: RefreshableBody(
          onRefresh: _load,
          child: const RefreshPlaceholder(
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Factura')),
        body: RefreshableBody(
          onRefresh: _load,
          child: RefreshPlaceholder(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  FilledButton(
                    onPressed: _load,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          ),
        ),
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
      body: RefreshableBody(
        onRefresh: _load,
        child: SingleChildScrollView(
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
                              color: colors.onSurface,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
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
                child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  child: Chip(
                    key: ValueKey(inv.state),
                    avatar: const Icon(Icons.receipt_long_outlined),
                    label: Text(inv.state),
                  ),
                ),
              ),
              Text(
                'Emisor: ${inv.issuedByUserName?.isNotEmpty == true ? inv.issuedByUserName : inv.issuedByUserId ?? 'No disponible'}',
              ),
              if (inv.issuedByUserId != null)
                SelectableText(
                  'Identificador del emisor: ${inv.issuedByUserId}',
                ),
              SelectableText(
                'Jornada asociada: ${inv.businessDayId ?? 'Sin jornada asociada'}',
              ),
              const SizedBox(height: 12),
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
                PaymentRecordCard(payment: payment),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (inv.state == 'PendingVerification') ...[
                    FilledButton(
                      onPressed: _confirming ? null : _confirm,
                      child: Semantics(
                        liveRegion: _confirming,
                        child: IndexedStack(
                          alignment: Alignment.center,
                          index: _confirming ? 1 : 0,
                          children: const [
                            Text('Confirmar transferencia'),
                            Text('Confirmando…'),
                          ],
                        ),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: _confirming ? null : _reject,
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
      ),
    );
  }
}
