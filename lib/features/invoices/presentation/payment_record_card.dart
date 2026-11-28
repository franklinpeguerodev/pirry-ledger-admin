import 'package:flutter/material.dart';

import '../../../shared/widgets/sales_card.dart';
import '../../../shared/widgets/user_reference.dart';
import '../../notifications/presentation/notification_format.dart';
import '../data/invoice_models.dart';

class PaymentRecordCard extends StatelessWidget {
  const PaymentRecordCard({required this.payment, this.actions, super.key});
  final InvoicePayment payment;
  final Widget? actions;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = switch (payment.status) {
      'Registered' => 'Pendiente de confirmar',
      'Confirmed' => 'Confirmado',
      'Rejected' => 'Rechazado',
      _ => 'Estado no disponible',
    };
    final method = switch (payment.method) {
      'Cash' => 'Efectivo',
      'Transfer' => 'Transferencia',
      _ => 'Otro método',
    };
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExpansionTile(
            key: ValueKey('payment-${payment.id}'),
            tilePadding: const EdgeInsets.all(16),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            expansionAnimationStyle: AnimationStyle(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${payment.kind == 'Debt' ? 'Abono' : 'Pago de venta'} · $method',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  formatReportMoney(payment.amount),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(
                    payment.status == 'Confirmed'
                        ? Icons.check_circle_outline
                        : payment.status == 'Rejected'
                        ? Icons.cancel_outlined
                        : Icons.schedule_rounded,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(status)),
                ],
              ),
            ),
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (payment.receivedAmount != null)
                    Text(
                      'Recibido: ${formatReportMoney(payment.receivedAmount!)}',
                    ),
                  if (payment.changeAmount != null)
                    Text('Cambio: ${formatReportMoney(payment.changeAmount!)}'),
                  const SizedBox(height: 8),
                  Text(
                    'Registrado: ${notificationDate(payment.registeredAtUtc)}',
                  ),
                  UserReference(
                    label: 'Registrado por',
                    userId: payment.registeredByUserId,
                  ),
                  if (payment.resolvedAtUtc != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Resuelto: ${notificationDate(payment.resolvedAtUtc!)}',
                    ),
                  ],
                  if (payment.resolvedByUserId != null)
                    UserReference(
                      label: 'Resuelto por',
                      userId: payment.resolvedByUserId!,
                    ),
                  if (payment.rejectionReason?.isNotEmpty == true) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Motivo del rechazo',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    SelectableText(payment.rejectionReason!),
                  ],
                ],
              ),
            ],
          ),
          if (actions != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: actions!,
            ),
        ],
      ),
    );
  }
}
