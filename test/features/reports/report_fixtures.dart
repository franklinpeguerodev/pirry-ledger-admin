import 'package:pirry_ledger_admin/features/reports/data/reports_repository.dart';

Map<String, dynamic> fixture(ReportKind kind) {
  final methods = {
    'cash': 100,
    'confirmedTransfers': 20,
    'pendingTransfers': 30,
    'debt': 40,
  };
  final exclusions = {
    'issuedCount': 10,
    'pendingCancellation': {'count': 1, 'amount': 25},
    'cancelled': {'count': 2, 'amount': 50},
    'notDelivered': {'count': 1, 'amount': 10},
  };
  final counts = {
    'pending': 1,
    'approved': 2,
    'applied': 3,
    'rejected': 4,
    'total': 10,
  };
  final closing = {
    'sold': 190,
    ...methods,
    'pendingCancellation': 25,
    'cancelled': 50,
    'notDelivered': 10,
  };
  final totals = switch (kind) {
    ReportKind.sales => {'invoiceCount': 10, 'sold': 190, 'methods': methods},
    ReportKind.collections => methods,
    ReportKind.products => {'invoiceCount': 10, 'units': 15, 'amount': 190},
    ReportKind.exclusions => {
      'values': exclusions,
      'pendingCancellationPercentage': 10,
      'cancelledPercentage': 20,
    },
    ReportKind.employees => {
      'issuedCount': 10,
      'soldCount': 6,
      'sold': 190,
      'methods': methods,
      'pendingCancellation': {'count': 1, 'amount': 25},
      'cancelled': {'count': 2, 'amount': 50},
      'notDelivered': {'count': 1, 'amount': 10},
    },
    ReportKind.pendingDebts || ReportKind.settledDebts => {
      'invoiceCount': 51,
      'totalInvoiced': 5000,
      'outstanding': 1200,
    },
    ReportKind.closings => {
      'count': 51,
      'closedCount': 50,
      'reopenedCount': 1,
      'closedTotals': closing,
    },
    _ => <String, dynamic>{},
  };
  final row = switch (kind) {
    ReportKind.sales => {
      'branchId': 'sucursal',
      'period': '2026-11-27',
      'invoiceCount': 10,
      'sold': 190,
      'methods': methods,
    },
    ReportKind.collections => {'branchId': 'sucursal', 'methods': methods},
    ReportKind.products => {
      'branchId': 'sucursal',
      'name': 'Hamburguesa',
      'units': 15,
      'amount': 190,
      'invoiceCount': 10,
    },
    ReportKind.employees => {
      'branchId': 'sucursal',
      'userId': 'usuario',
      'historicalName': 'Ana',
      ...totals,
    },
    ReportKind.exclusions => {'branchId': 'sucursal', ...exclusions},
    ReportKind.openSales => {
      'businessDayId': 'jornada',
      'branchId': 'sucursal',
      'businessDate': '2026-11-27',
      'sold': 190,
    },
    _ => <String, dynamic>{},
  };
  final pageItem = kind == ReportKind.closings
      ? {
          'businessDayId': 'jornada',
          'branchId': 'sucursal',
          'businessDate': '2026-11-27',
          'closedAtUtc': '2026-11-27T20:00:00Z',
          'closedByUserId': 'admin',
          'isReopened': true,
          'closing': closing,
          'status': 'Jornada reabierta',
        }
      : {
          'invoiceId': 'factura',
          'branchId': 'sucursal',
          'branchName': 'Centro',
          'businessDate': '2026-11-27',
          'issuedAtUtc': '2026-11-27T12:00:00Z',
          'debtorName': 'Cliente',
          'invoiceTotal': 200,
          'outstanding': 100,
          'hasPendingTransfer': true,
          'paidAtUtc': null,
        };
  return {
    'from': '2026-11-01',
    'to': '2026-11-27',
    'sold': 190,
    'counts': counts,
    'totals': totals,
    'branches': [
      {
        'branchId': 'sucursal',
        'branchName': 'Centro',
        'isGlobal': false,
        'counts': counts,
        'totals': kind == ReportKind.openSales
            ? 190
            : kind == ReportKind.exclusions
            ? exclusions
            : totals,
        'rows': [if (!kind.hasPages && kind != ReportKind.permissions) row],
      },
    ],
    'periods': [
      {'period': '2026-11-27', 'totals': totals},
    ],
    'products': [
      {'name': 'Hamburguesa', 'units': 15, 'amount': 190, 'invoiceCount': 10},
    ],
    'employees': [
      {'userId': 'usuario', 'historicalName': 'Ana', 'totals': totals},
    ],
    if (kind.hasPages)
      'page': {
        'items': [pageItem],
        'totalCount': 51,
        'offset': 0,
        'limit': 25,
        'totalInvoiced': 5000,
        'outstanding': 1200,
        'closedCount': 50,
        'reopenedCount': 1,
        'closedTotals': closing,
      },
  };
}
