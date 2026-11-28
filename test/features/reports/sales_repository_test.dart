import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_core/core/http/api_client.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/reports/data/sales_repository.dart';

class ReportClient extends Fake implements ApiClient {
  String? path;
  dynamic response;
  Object? error;
  @override
  Future<dynamic> get(String path) async {
    this.path = path;
    if (error != null) throw error!;
    return response;
  }
}

void main() {
  for (final (instant, from, to) in [
    (DateTime.utc(2026, 11, 27, 18), '2026-11-23', '2026-11-27'),
    // En RD todavía es domingo aunque UTC ya sea lunes.
    (DateTime.utc(2026, 11, 30, 3, 59), '2026-11-23', '2026-11-29'),
    (DateTime.utc(2026, 11, 30, 4), '2026-11-30', '2026-11-30'),
    (DateTime.utc(2027, 1, 1, 18), '2026-12-28', '2027-01-01'),
  ]) {
    test(
      'La semana de $instant usa lunes hasta hoy en horario dominicano',
      () async {
        final client = ReportClient()
          ..response = {
            'totals': {'sold': 1250.75, 'invoiceCount': 4},
            'branches': [
              {
                'branchId': 'uno',
                'branchName': 'Centro',
                'rows': [],
                'totals': {'sold': 1250.75, 'invoiceCount': 4},
              },
              {
                'branchId': 'dos',
                'branchName': 'Norte',
                'rows': [],
                'totals': {'sold': 0, 'invoiceCount': 0},
              },
            ],
          };
        final report = await SalesRepository(
          client,
          clock: () => instant,
        ).currentWeekSales();
        final uri = Uri.parse(client.path!);
        expect(uri.path, '/api/reports/business/sales');
        expect(uri.queryParameters, {
          'from': from,
          'to': to,
          'grouping': 'Week',
        });
        expect(reportDate(report.from), from);
        expect(reportDate(report.to), to);
        expect(report.sales.sold, 1250.75);
        expect(report.sales.branches.map((branch) => branch.sold), [
          1250.75,
          0,
        ]);
      },
    );
  }

  test(
    'La semana sin ventas conserva el cero confirmado por el servidor',
    () async {
      final client = ReportClient()
        ..response = {
          'totals': {'sold': 0, 'invoiceCount': 0},
          'branches': [],
        };
      final report = await SalesRepository(client).currentWeekSales();
      expect(report.sales.sold, 0);
    },
  );

  test(
    'Un reporte semanal rechazado conserva el error sin convertirlo en cero',
    () async {
      final error = ApiException(
        'No tienes acceso al reporte.',
        statusCode: 403,
      );
      final client = ReportClient()..error = error;
      await expectLater(
        SalesRepository(client).currentWeekSales(),
        throwsA(same(error)),
      );
    },
  );

  test('Las ventas abiertas conservan el total del servidor y sucursales sin actividad', () async {
    final client = ReportClient()
      ..response = {
        'sold': 120.5,
        'branches': [
          {
            'branchId': 'uno',
            'branchName': 'Centro',
            'rows': [],
            'totals': 120.5,
          },
          {'branchId': 'dos', 'branchName': 'Norte', 'rows': [], 'totals': 0},
        ],
      };
    final report = await SalesRepository(client).openSales();
    expect(client.path, '/api/reports/business/open-sales');
    expect(report.sold, 120.5);
    expect(report.branches.map((b) => b.name), ['Centro', 'Norte']);
    expect(report.branches.last.sold, 0);
  });

  test(
    'El histórico envía fechas y agrupación y lee los totales por sucursal',
    () async {
      final client = ReportClient()
        ..response = {
          'totals': {'sold': 650, 'invoiceCount': 3},
          'branches': [
            {
              'branchId': 'uno',
              'branchName': 'Centro',
              'rows': [],
              'totals': {'sold': 650, 'invoiceCount': 3},
            },
          ],
        };
      final report = await SalesRepository(client)
          .closedSales(DateTime(2026, 11), DateTime(2026, 11, 27));
      final uri = Uri.parse(client.path!);
      expect(uri.path, '/api/reports/business/sales');
      expect(uri.queryParameters, {
        'from': '2026-11-01',
        'to': '2026-11-27',
        'grouping': 'Day',
      });
      expect(report.sold, 650);
      expect(report.branches.single.sold, 650);
    },
  );

  test('El reporte vacío conserva el cero recibido', () {
    final report = SalesOverview.open({'sold': 0, 'branches': []});
    expect(report.sold, 0);
    expect(report.branches, isEmpty);
  });

  test('El filtro envía únicamente la sucursal seleccionada', () async {
    final client = ReportClient()
      ..response = {
        'totals': {'sold': 0},
        'branches': [],
      };
    await SalesRepository(client).closedSales(
      DateTime(2026, 11),
      DateTime(2026, 11, 27),
      branchId: 'sucursal',
    );
    expect(Uri.parse(client.path!).queryParameters['branchIds'], 'sucursal');
  });
}
