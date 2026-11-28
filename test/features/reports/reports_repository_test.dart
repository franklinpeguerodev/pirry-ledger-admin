import 'report_fixtures.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_core/core/http/api_client.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/reports/data/reports_repository.dart';
import 'package:pirry_ledger_admin/features/reports/data/report_result.dart';

class Client extends Fake implements ApiClient {
  Uri? uri;
  Map<String, dynamic> response = {};
  ApiException? error;
  @override
  Future<dynamic> get(String path) async {
    uri = Uri.parse(path);
    if (error != null) throw error!;
    return response;
  }
}

void main() {
  final paths = [
    'business/sales',
    'business/collections',
    'business/products',
    'business/exclusions',
    'business/employees',
    'business/debts/pending',
    'business/debts/settled',
    'business/closings',
    'business/open-sales',
    'permission-requests',
  ];
  for (final kind in ReportKind.values) {
    test(
      'El reporte ${kind.label} consulta su ruta y presenta la respuesta completa',
      () async {
        final client = Client()..response = fixture(kind);
        final query = ReportQuery(
          kind: kind,
          from: DateTime(2026, 11),
          to: DateTime(2026, 11, 27),
          branchIds: ['uno', 'dos'],
          productNames: ['Pan A', 'pan A'],
          grouping: 'Week',
          offset: 25,
          limit: 25,
        );
        final data = await ReportsRepository(client).fetch(query);
        expect(client.uri!.path, '/api/reports/${paths[kind.index]}');
        expect(client.uri!.queryParametersAll['branchIds'], ['uno', 'dos']);
        expect(client.uri!.queryParameters.containsKey('from'), kind.hasDates);
        expect(client.uri!.queryParameters.containsKey('to'), kind.hasDates);
        expect(
          client.uri!.queryParametersAll['productNames'],
          kind.hasProducts ? ['Pan A', 'pan A'] : null,
        );
        expect(
          client.uri!.queryParameters['grouping'],
          kind == ReportKind.sales ? 'Week' : null,
        );
        expect(
          client.uri!.queryParameters['offset'],
          kind.hasPages ? '25' : null,
        );
        expect(
          client.uri!.queryParameters['limit'],
          kind.hasPages ? '25' : null,
        );
        final result = ReportResult.fromJson(kind, data);
        expect(result.summary, isNotEmpty);
        expect(result.branches.single.title, 'Centro');
        expect(result.branches.single.values, isNotEmpty);
        if (kind.hasPages) {
          expect(result.totalCount, 51);
          expect(result.hasNext, isTrue);
          expect(result.details.single.values, isNotEmpty);
        }
      },
    );
  }

  test(
    'El filtro de productos permite que el servidor omita métodos de cobro',
    () {
      final json = fixture(ReportKind.sales);
      (json['totals'] as Map).remove('methods');
      final result = ReportResult.fromJson(ReportKind.sales, json);
      expect(result.summary.map((item) => item.label), ['Facturas', 'Ventas']);
    },
  );

  test('Una página vacía conserva el total global y permite volver atrás', () {
    final json = fixture(ReportKind.pendingDebts);
    json['page']['items'] = [];
    json['page']['offset'] = 75;
    final result = ReportResult.fromJson(ReportKind.pendingDebts, json);
    expect(result.details, isEmpty);
    expect(result.totalCount, 51);
    expect(result.offset, 75);
    expect(result.hasNext, isFalse);
    expect(
      result.summary
          .singleWhere((item) => item.label == 'Saldo pendiente confirmado')
          .value,
      1200,
    );
  });

  test(
    'El cierre reabierto conserva su copia y los totales cerrados del servidor',
    () {
      final result = ReportResult.fromJson(
        ReportKind.closings,
        fixture(ReportKind.closings),
      );
      expect(
        result.details.single.values
            .singleWhere((item) => item.label == 'Reabierta')
            .value,
        true,
      );
      expect(
        result.summary
            .singleWhere(
              (item) => item.label == 'Totales de jornadas cerradas · Ventas',
            )
            .value,
        190,
      );
    },
  );

  test('Un error del servidor se conserva para la interfaz', () async {
    final client = Client()
      ..error = ApiException('Acceso denegado.', statusCode: 403);
    await expectLater(
      ReportsRepository(client).fetch(
        ReportQuery(
          kind: ReportKind.sales,
          from: DateTime(2026),
          to: DateTime(2026),
        ),
      ),
      throwsA(
        isA<ApiException>().having((error) => error.statusCode, 'estado', 403),
      ),
    );
  });
}
