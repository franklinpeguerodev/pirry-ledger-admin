import '../../../shared/widgets/refreshable_body.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../providers.dart';
import '../../../shared/widgets/sales_card.dart';
import '../../invoices/data/invoice_models.dart';
import '../../invoices/presentation/invoice_action_dialog.dart';
import '../../invoices/presentation/payment_record_card.dart';
import '../../notifications/notification_providers.dart';
import '../../notifications/presentation/notification_format.dart';
import '../data/debts_repository.dart';

class DebtDetailScreen extends ConsumerStatefulWidget {
  const DebtDetailScreen({required this.id, super.key});
  final String id;
  @override
  ConsumerState<DebtDetailScreen> createState() => _DebtDetailScreenState();
}

class _DebtDetailScreenState extends ConsumerState<DebtDetailScreen> {
  late Future<(DebtSummary, DebtHistory)> _detail;
  @override
  void initState() {
    super.initState();
    _detail = _fetch();
  }

  Future<(DebtSummary, DebtHistory)> _fetch() async {
    final repository = ref.read(debtsRepositoryProvider);
    final summary = await repository.get(widget.id);
    final history = await repository.history(widget.id);
    return (summary, history);
  }

  void _reload() => setState(() {
    _detail = _fetch();
  });

  Future<void> _payment() async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => InvoiceActionDialog(
        repository: ref.read(invoicesRepositoryProvider),
        invoiceId: widget.id,
        isPayment: true,
      ),
    );
    if (!mounted || saved != true) return;
    _updated();
  }

  void _updated() {
    ref.invalidate(openSalesProvider);
    ref.invalidate(notificationInboxProvider);
    _reload();
  }

  Future<void> _resolve(InvoicePayment payment, bool approve) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _TransferDialog(
        repository: ref.read(debtsRepositoryProvider),
        invoiceId: widget.id,
        payment: payment,
        approve: approve,
      ),
    );
    if (!mounted || saved != true) return;
    _updated();
  }

  Future<void> _refresh() async {
    _reload();
    await waitForRefresh(_detail);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Detalle de deuda'),
      actions: [
        IconButton(
          tooltip: 'Actualizar deuda',
          onPressed: _reload,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: RefreshableBody(
      onRefresh: _refresh,
      child: FutureBuilder<(DebtSummary, DebtHistory)>(
        future: _detail,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const RefreshPlaceholder(
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return RefreshPlaceholder(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(notificationError(snapshot.error!)),
                    TextButton(
                      onPressed: _reload,
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            );
          }
          final (debt, history) = snapshot.requireData;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                debt.debtorName ?? 'Deuda',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Text(
                'Saldo confirmado pendiente',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              Text(
                formatReportMoney(debt.outstandingAmount),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              if (debt.total != null)
                Text('Importe original: ${formatReportMoney(debt.total!)}'),
              if (debt.issuedAtUtc != null)
                Text('Emisión: ${notificationDate(debt.issuedAtUtc!)}'),
              Text(debt.isSettled ? 'Deuda saldada' : 'Deuda pendiente'),
              if (debt.hasPendingTransfer)
                const Text(
                  'Hay transferencias pendientes de confirmar. El saldo se conserva hasta su confirmación.',
                ),
              if (history.paidAtUtc != null)
                Text('Saldada: ${notificationDate(history.paidAtUtc!)}'),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (!debt.isSettled)
                    FilledButton.icon(
                      onPressed: _payment,
                      icon: const Icon(Icons.add),
                      label: const Text('Registrar abono'),
                    ),
                  OutlinedButton(
                    onPressed: () async {
                      await context.push('/invoices/${widget.id}');
                      if (mounted) _reload();
                    },
                    child: const Text('Ver factura'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'Historial de pagos',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (history.payments.isEmpty)
                const Text('Sin pagos registrados.'),
              for (final payment in history.payments)
                PaymentRecordCard(
                  payment: payment,
                  actions:
                      payment.method == 'Transfer' &&
                          payment.status == 'Registered'
                      ? Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            TextButton(
                              onPressed: () => _resolve(payment, true),
                              child: const Text('Confirmar transferencia'),
                            ),
                            TextButton(
                              onPressed: () => _resolve(payment, false),
                              child: const Text('Rechazar transferencia'),
                            ),
                          ],
                        )
                      : null,
                ),
            ],
          );
        },
      ),
    ),
  );
}

class _TransferDialog extends StatefulWidget {
  const _TransferDialog({
    required this.repository,
    required this.invoiceId,
    required this.payment,
    required this.approve,
  });
  final DebtsRepository repository;
  final String invoiceId;
  final InvoicePayment payment;
  final bool approve;
  @override
  State<_TransferDialog> createState() => _TransferDialogState();
}

class _TransferDialogState extends State<_TransferDialog> {
  final _form = GlobalKey<FormState>();
  String _reason = '';
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (widget.approve) {
        await widget.repository.confirm(widget.invoiceId, widget.payment.id);
      } else {
        await widget.repository.reject(
          widget.invoiceId,
          widget.payment.id,
          _reason.trim(),
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = notificationError(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: Text(
        widget.approve ? 'Confirmar transferencia' : 'Rechazar transferencia',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(formatReportMoney(widget.payment.amount)),
              if (!widget.approve)
                TextFormField(
                  enabled: !_saving,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Motivo del rechazo',
                  ),
                  onChanged: (value) => _reason = value,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Indica el motivo.'
                      : null,
                ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Procesando…' : 'Confirmar'),
        ),
      ],
    ),
  );
}
