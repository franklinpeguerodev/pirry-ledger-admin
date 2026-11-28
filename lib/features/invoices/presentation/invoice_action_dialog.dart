import 'package:flutter/material.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';

import '../data/invoices_repository.dart';

class InvoiceActionDialog extends StatefulWidget {
  const InvoiceActionDialog({
    required this.repository,
    required this.invoiceId,
    required this.isPayment,
    super.key,
  });

  final InvoicesRepository repository;
  final String invoiceId;
  final bool isPayment;

  @override
  State<InvoiceActionDialog> createState() => _InvoiceActionDialogState();
}

class _InvoiceActionDialogState extends State<InvoiceActionDialog> {
  final _form = GlobalKey<FormState>();
  final _debtor = TextEditingController();
  final _reason = TextEditingController();
  final _amount = TextEditingController();
  String _method = 'Cash';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _debtor.dispose();
    _reason.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (widget.isPayment) {
        await widget.repository.registerDebtPayment(
          widget.invoiceId,
          double.parse(_amount.text.trim().replaceAll(',', '.')),
          method: _method,
        );
      } else {
        await widget.repository.rejectTransfer(
          widget.invoiceId,
          _debtor.text.trim(),
          reason: _reason.text.trim(),
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is ApiException
            ? error.message
            : 'No se pudo completar la operación.';
      });
    }
  }

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? 'Este campo es obligatorio.'
      : null;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(
          widget.isPayment ? 'Registrar abono' : 'Rechazar transferencia',
        ),
        content: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.isPayment) ...[
                  TextFormField(
                    controller: _amount,
                    enabled: !_saving,
                    decoration: const InputDecoration(
                      labelText: 'Monto en RD\$',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (value) {
                      final amount = double.tryParse(
                        (value ?? '').trim().replaceAll(',', '.'),
                      );
                      return amount == null || !amount.isFinite || amount <= 0
                          ? 'Introduce un monto mayor que cero.'
                          : null;
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _method,
                    decoration: const InputDecoration(
                      labelText: 'Método de pago',
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Cash', child: Text('Efectivo')),
                      DropdownMenuItem(
                        value: 'Transfer',
                        child: Text('Transferencia'),
                      ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _method = value!),
                  ),
                  if (_method == 'Transfer')
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                        'El saldo se actualizará al confirmar la transferencia.',
                      ),
                    ),
                ] else ...[
                  TextFormField(
                    controller: _debtor,
                    enabled: !_saving,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del deudor',
                    ),
                    validator: _required,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _reason,
                    enabled: !_saving,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Motivo del rechazo',
                    ),
                    validator: _required,
                  ),
                ],
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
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
}
