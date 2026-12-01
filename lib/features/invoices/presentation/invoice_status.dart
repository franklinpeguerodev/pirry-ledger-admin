import '../../../core/widgets/status_chip.dart';

enum InvoiceStatus {
  all(null, 'Todas', '', AppStatusTone.info),
  notDelivered(
    'NotDelivered',
    'Sin entregar',
    'Sin entregar',
    AppStatusTone.info,
  ),
  inDebt('InDebt', 'En deuda', 'Con deuda', AppStatusTone.warning),
  paid('Paid', 'Pagadas', 'Pagada', AppStatusTone.success),
  cancelled('Cancelled', 'Canceladas', 'Cancelada', AppStatusTone.danger),
  pending('Issued', 'Pendientes', 'Pendiente', AppStatusTone.info),
  verification(
    'PendingVerification',
    'Por verificar',
    'Por verificar',
    AppStatusTone.warning,
  ),
  draft('Draft', 'Borradores', 'Borrador', AppStatusTone.info);

  const InvoiceStatus(this.state, this.filterLabel, this.label, this.tone);

  final String? state;
  final String filterLabel;
  final String label;
  final AppStatusTone tone;

  static InvoiceStatus? fromState(String state) =>
      values.where((status) => status.state == state).firstOrNull;
}
