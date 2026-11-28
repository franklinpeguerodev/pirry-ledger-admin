import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_core/core/http/api_client.dart';
import 'package:pirry_ledger_core/core/http/api_exception.dart';
import 'package:pirry_ledger_admin/features/debts/data/debts_repository.dart';

import 'operation_fixtures.dart';

class Client extends Fake implements ApiClient {
  String? method;
  String? path;
  Map<String, dynamic>? body;
  dynamic response;
  ApiException? error;
  @override
  Future<dynamic> get(String path) async {
    method = 'GET';
    this.path = path;
    if (error != null) throw error!;
    return response;
  }

  @override
  Future<dynamic> post(String path, {Map<String, dynamic>? body}) async {
    method = 'POST';
    this.path = path;
    this.body = body;
    if (error != null) throw error!;
    return response;
  }
}

void main() {
  test('La lista operativa filtra la sucursal y conserva saldo y transferencia pendiente', () async {
    final client = Client()..response = [debtFixture()];
    final items = await DebtsRepository(client).list(branchId: 'sucursal');
    final uri = Uri.parse(client.path!);
    expect(uri.path, '/api/billing/debts');
    expect(uri.queryParameters, {'branchId': 'sucursal'});
    expect(items.single.outstandingAmount, 100);
    expect(items.single.hasPendingTransfer, true);
    expect(items.single.debtorName, 'Cliente de prueba');
  });
  test('El detalle consulta el resumen de la deuda', () async {
    final client = Client()..response = debtFixture();
    final result = await DebtsRepository(client).get('factura');
    expect(client.path, '/api/billing/debts/factura');
    expect(result.branchId, 'sucursal');
    expect(result.total, 150);
  });
  test(
    'El historial administrativo conserva los datos de resolución',
    () async {
      final data = historyFixture();
      data['payments'][0]['resolvedAtUtc'] = '2026-11-27T14:00:00Z';
      data['payments'][0]['resolvedByUserId'] = 'admin';
      data['payments'][0]['rejectionReason'] = 'No recibida';
      final client = Client()..response = data;
      final result = await DebtsRepository(client).history('factura');
      expect(client.path, '/api/admin/debts/factura/payments');
      expect(result.payments.single.resolvedByUserId, 'admin');
      expect(result.payments.single.rejectionReason, 'No recibida');
    },
  );
  test('La confirmación actúa sobre el pago seleccionado', () async {
    final client = Client()..response = debtFixture();
    await DebtsRepository(client).confirm('factura', 'abono');
    expect(client.method, 'POST');
    expect(client.path, '/api/admin/debts/factura/payments/abono/confirm');
  });
  test('El rechazo envía el motivo del pago seleccionado', () async {
    final client = Client()..response = debtFixture();
    await DebtsRepository(client).reject('factura', 'abono', 'No recibida');
    expect(client.path, '/api/admin/debts/factura/payments/abono/reject');
    expect(client.body, {'reason': 'No recibida'});
  });
}
