import 'reports_repository.dart';

enum ReportValueFormat { number, money, percent, date, boolean, text }

class ReportValue {
  const ReportValue(this.label, this.value, this.format, {this.key});
  final String label;
  final Object value;
  final ReportValueFormat format;
  final String? key;
}

class ReportEntry {
  const ReportEntry(this.title, this.values, {this.rows = const []});
  final String title;
  final List<ReportValue> values;
  final List<ReportEntry> rows;

  num? number(String key) => reportNumber(values, key);
}

num? reportNumber(List<ReportValue> values, String key) {
  for (final value in values) {
    if (value.key == key && value.value is num) return value.value as num;
  }
  return null;
}

class ReportResult {
  const ReportResult({
    required this.summary,
    required this.branches,
    required this.details,
    this.totalCount = 0,
    this.offset = 0,
    this.limit = 50,
  });
  final List<ReportValue> summary;
  final List<ReportEntry> branches;
  final List<ReportEntry> details;
  final int totalCount;
  final int offset;
  final int limit;
  bool get hasNext => offset + limit < totalCount;

  factory ReportResult.fromJson(ReportKind kind, Map<String, dynamic> json) {
    final branches = (json['branches'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final names = {
      for (final branch in branches)
        branch['branchId']: branch['branchName'] as String,
    };
    final page = json['page'] as Map<String, dynamic>?;
    final summary = switch (kind) {
      ReportKind.openSales => {'sold': json['sold']},
      ReportKind.permissions => json['counts'] as Map<String, dynamic>,
      _ => (page ?? json['totals']) as Map<String, dynamic>,
    };
    final details = switch (kind) {
      ReportKind.sales => [
        for (final row in json['periods'] as List<dynamic>)
          ReportEntry(row['period'] as String, reportValues(row['totals'])),
      ],
      ReportKind.products => [
        for (final row in json['products'] as List<dynamic>)
          ReportEntry(row['name'] as String, reportValues(row)),
      ],
      ReportKind.employees => [
        for (final row in json['employees'] as List<dynamic>)
          ReportEntry(
            '${row['historicalName']} · ${row['userId']}',
            reportValues(row['totals']),
          ),
      ],
      _ => [
        for (final row in (page?['items'] as List<dynamic>? ?? []))
          _reportRow(row as Map<String, dynamic>, names),
      ],
    };
    return ReportResult(
      summary: reportValues(summary),
      branches: [
        for (final branch in branches)
          ReportEntry(
            branch['branchName'] as String,
            kind == ReportKind.openSales
                ? reportValues({'sold': branch['totals']})
                : reportValues(
                    branch[kind == ReportKind.permissions
                        ? 'counts'
                        : 'totals'],
                  ),
            rows: [
              for (final row in (branch['rows'] as List<dynamic>? ?? []))
                _reportRow(row as Map<String, dynamic>, names),
            ],
          ),
      ],
      details: details,
      totalCount: page?['totalCount'] as int? ?? 0,
      offset: page?['offset'] as int? ?? 0,
      limit: page?['limit'] as int? ?? 50,
    );
  }
}

ReportEntry _reportRow(Map<String, dynamic> row, Map<dynamic, String> names) {
  final title =
      row['name'] ??
      row['historicalName'] ??
      row['debtorName'] ??
      row['period'] ??
      row['businessDate'] ??
      names[row['branchId']] ??
      'Detalle';
  return ReportEntry(title.toString(), reportValues(row));
}

// Campos públicos de los diez contratos de reportes, con sus etiquetas y formatos.
const _fields = <String, (String, ReportValueFormat)>{
  'branchName': ('Sucursal', ReportValueFormat.text),
  'userId': ('Empleado', ReportValueFormat.text),
  'sold': ('Ventas', ReportValueFormat.money),
  'invoiceCount': ('Facturas', ReportValueFormat.number),
  'issuedCount': ('Emitidas', ReportValueFormat.number),
  'soldCount': ('Vendidas', ReportValueFormat.number),
  'units': ('Unidades', ReportValueFormat.number),
  'amount': ('Importe', ReportValueFormat.money),
  'cash': ('Efectivo', ReportValueFormat.money),
  'confirmedTransfers': ('Transferencias confirmadas', ReportValueFormat.money),
  'pendingTransfers': ('Transferencias pendientes', ReportValueFormat.money),
  'debt': ('Fiado', ReportValueFormat.money),
  'outstanding': ('Saldo pendiente confirmado', ReportValueFormat.money),
  'invoiceTotal': ('Importe original', ReportValueFormat.money),
  'totalInvoiced': ('Total facturado', ReportValueFormat.money),
  'totalCount': ('Registros del filtro completo', ReportValueFormat.number),
  'count': ('Cantidad', ReportValueFormat.number),
  'closedCount': ('Jornadas cerradas', ReportValueFormat.number),
  'reopenedCount': ('Jornadas reabiertas', ReportValueFormat.number),
  'pending': ('Pendientes', ReportValueFormat.number),
  'approved': ('Aprobadas', ReportValueFormat.number),
  'applied': ('Aplicadas', ReportValueFormat.number),
  'rejected': ('Rechazadas', ReportValueFormat.number),
  'total': ('Total', ReportValueFormat.number),
  'pendingCancellationPercentage': (
    'Anulaciones pendientes',
    ReportValueFormat.percent,
  ),
  'cancelledPercentage': ('Anuladas', ReportValueFormat.percent),
  'hasPendingTransfer': ('Transferencia pendiente', ReportValueFormat.boolean),
  'isReopened': ('Reabierta', ReportValueFormat.boolean),
  'businessDate': ('Jornada', ReportValueFormat.text),
  'period': ('Período', ReportValueFormat.text),
  'issuedAtUtc': ('Emisión', ReportValueFormat.date),
  'paidAtUtc': ('Pago que saldó la deuda', ReportValueFormat.date),
  'closedAtUtc': ('Cierre', ReportValueFormat.date),
  'closedByUserId': ('Cerrada por', ReportValueFormat.text),
  'invoiceId': ('Factura', ReportValueFormat.text),
  'businessDayId': ('Identificador de jornada', ReportValueFormat.text),
  'status': ('Estado', ReportValueFormat.text),
};
const _groups = {
  'methods': 'Métodos de cobro',
  'values': '',
  'pendingCancellation': 'Anulación pendiente',
  'cancelled': 'Anulada',
  'notDelivered': 'No entregada',
  'closedTotals': 'Totales de jornadas cerradas',
  'closing': 'Copia del cierre',
};

List<ReportValue> reportValues(Map<String, dynamic> json) => [
  for (final field in json.entries)
    if (field.value != null)
      if (_fields[field.key] case final definition?)
        ReportValue(
          definition.$1,
          field.value as Object,
          definition.$2,
          key: field.key,
        )
      else if (_groups[field.key] case final group?)
        ..._groupValues(group, field.value),
];

List<ReportValue> _groupValues(String group, dynamic value) {
  if (value is num) return [ReportValue(group, value, ReportValueFormat.money)];
  return [
    for (final item in reportValues(value as Map<String, dynamic>))
      ReportValue(
        group.isEmpty ? item.label : '$group · ${item.label}',
        item.value,
        item.format,
        key: item.key,
      ),
  ];
}
