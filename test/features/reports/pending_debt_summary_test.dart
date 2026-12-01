import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_admin/features/reports/data/reports_repository.dart';
import 'package:pirry_ledger_core/core/http/api_client.dart';

class _ClienteReporteSimulado extends Fake implements ApiClient {
  Uri? request;

  @override
  Future<dynamic> get(String path) async {
    request = Uri.parse(path);
    return {
      'page': {
        'outstanding': 1600.25,
        'totalCount': 4,
        'items': [
          {'outstanding': 100},
        ],
      },
    };
  }
}

void main() {
  test(
    'Usa el saldo y el conteo agregados de la respuesta, no los de la página',
    () async {
      final client = _ClienteReporteSimulado();

      final summary = await ReportsRepository(client).pendingDebtSummary(
        from: DateTime.utc(2026, 11),
        to: DateTime.utc(2026, 11, 28),
        branchId: 'sucursal-simulada',
      );

      expect(client.request?.path, '/api/reports/business/debts/pending');
      expect(client.request?.queryParameters, {
        'from': '2026-11-01',
        'to': '2026-11-28',
        'branchIds': 'sucursal-simulada',
        'offset': '0',
        'limit': '1',
      });
      expect(summary, (outstanding: 1600.25, count: 4));
    },
  );
}
