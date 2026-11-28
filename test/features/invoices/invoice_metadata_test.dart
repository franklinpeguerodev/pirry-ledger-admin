import 'package:flutter_test/flutter_test.dart';
import 'package:pirry_ledger_admin/features/invoices/data/invoice_models.dart';
import 'package:pirry_ledger_admin/features/permissions/data/permission_models.dart';

Map<String, dynamic> invoiceFixture() => {
  'id': '11111111-1111-1111-1111-111111111111',
  'state': 'Paid',
  'branchId': 'sucursal',
  'issuedAtUtc': '2026-11-27T12:00:00Z',
  'total': 100,
  'paidAmount': 100,
  'balance': 0,
};

void main() {
  test('La factura conserva el emisor y la jornada del backend', () {
    final invoice = Invoice.fromJson({
      ...invoiceFixture(),
      'issuedByUserId': 'emisor',
      'issuedByUserName': 'Ana',
      'businessDayId': 'jornada',
    });
    expect(invoice.issuedByUserId, 'emisor');
    expect(invoice.issuedByUserName, 'Ana');
    expect(invoice.businessDayId, 'jornada');
  });

  test('Las facturas anteriores admiten metadatos ausentes o jornada nula', () {
    final invoice = Invoice.fromJson({
      ...invoiceFixture(),
      'businessDayId': null,
    });
    expect(invoice.issuedByUserId, isNull);
    expect(invoice.issuedByUserName, isNull);
    expect(invoice.businessDayId, isNull);
    expect(invoice.total, 100);
  });

  test(
    'El permiso identifica únicamente una anulación con identificador canónico',
    () {
      PermissionRequest request(String permission) => PermissionRequest(
        id: 'solicitud',
        requesterId: 'emisor',
        requestedPermission: permission,
        state: 'Pending',
        createdAtUtc: DateTime.utc(2026, 11, 27),
      );
      const id = 'aaaaaaaa-1111-1111-1111-111111111111';
      expect(request('CancelInvoice:$id').cancellationInvoiceId, id);
      expect(
        request('CancelInvoice:${id.toUpperCase()}').cancellationInvoiceId,
        isNull,
      );
      expect(request('CancelInvoice:incorrecto').cancellationInvoiceId, isNull);
      expect(request('ChangePassword').cancellationInvoiceId, isNull);
    },
  );
}
