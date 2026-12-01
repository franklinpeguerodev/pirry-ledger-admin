import 'package:pirry_ledger_core/core/http/api_client.dart';

import 'sales_repository.dart';

enum ReportKind {
  sales('Ventas', 'business/sales'),
  collections('Cobros', 'business/collections'),
  products('Productos', 'business/products'),
  exclusions('Exclusiones', 'business/exclusions'),
  employees('Empleados', 'business/employees'),
  pendingDebts('Deudas pendientes', 'business/debts/pending'),
  settledDebts('Deudas saldadas', 'business/debts/settled'),
  closings('Cierres', 'business/closings'),
  openSales('Jornadas abiertas', 'business/open-sales'),
  permissions('Solicitudes de permiso', 'permission-requests');

  const ReportKind(this.label, this.path);
  final String label;
  final String path;
  bool get hasDates => this != openSales;
  bool get hasProducts =>
      this == sales || this == products || this == employees;
  bool get hasPages =>
      this == pendingDebts || this == settledDebts || this == closings;
  String get description => switch (this) {
    openSales => 'Ventas de las jornadas actualmente abiertas.',
    permissions => 'Solicitudes por estado y período.',
    pendingDebts || settledDebts => 'Deudas por jornada original. Las transferencias pendientes conservan el saldo.',
    closings => 'Copias de cierre guardadas. Las jornadas reabiertas se muestran como información y se excluyen del total cerrado.',
    collections => 'Cobros de venta de jornadas cerradas. Los abonos se consultan en deudas.',
    _ => 'Jornadas cerradas del período seleccionado.',
  };
}

class ReportQuery {
  const ReportQuery({
    required this.kind,
    required this.from,
    required this.to,
    this.branchIds = const [],
    this.productNames = const [],
    this.grouping = 'Day',
    this.offset = 0,
    this.limit = 50,
  });
  final ReportKind kind;
  final DateTime from;
  final DateTime to;
  final List<String> branchIds;
  final List<String> productNames;
  final String grouping;
  final int offset;
  final int limit;

  Uri get uri => Uri(
    path: '/api/reports/${kind.path}',
    queryParameters: {
      if (kind.hasDates) ...{'from': reportDate(from), 'to': reportDate(to)},
      if (branchIds.isNotEmpty) 'branchIds': branchIds,
      if (kind == ReportKind.sales) 'grouping': grouping,
      if (kind.hasProducts && productNames.isNotEmpty)
        'productNames': productNames,
      if (kind.hasPages) ...{'offset': '$offset', 'limit': '$limit'},
    },
  );
}

class ReportsRepository {
  ReportsRepository(this._client);
  final ApiClient _client;
  Future<Map<String, dynamic>> fetch(ReportQuery query) async =>
      await _client.get(query.uri.toString()) as Map<String, dynamic>;

  Future<({num outstanding, int count})> pendingDebtSummary({
    required DateTime from,
    required DateTime to,
    String? branchId,
  }) async {
    final result = await fetch(
      ReportQuery(
        kind: ReportKind.pendingDebts,
        from: from,
        to: to,
        branchIds: [if (branchId != null) branchId],
        limit: 1,
      ),
    );
    final page = result['page'] as Map<String, dynamic>;
    return (
      outstanding: page['outstanding'] as num,
      count: page['totalCount'] as int,
    );
  }
}
