Map<String, dynamic> debtFixture() => {
  'invoiceId': '11111111-1111-1111-1111-111111111111',
  'branchId': 'sucursal',
  'debtorName': 'Cliente de prueba',
  'issuedAtUtc': '2026-11-27T12:00:00Z',
  'total': 150,
  'outstandingAmount': 100,
  'hasPendingTransfer': true,
  'isSettled': false,
};

Map<String, dynamic> dayFixture({bool open = true, bool reopened = false}) => {
  'id': 'jornada',
  'branchId': 'sucursal',
  'businessDate': '2026-11-27',
  'openedAtUtc': '2026-11-27T12:00:00Z',
  'issueDeadlineUtc': '2026-11-28T20:00:00Z',
  'isOpen': open,
  'isReopened': reopened,
  'lastClosedAtUtc': open && !reopened ? null : '2026-11-27T20:00:00Z',
  'lastClosedByUserId': open && !reopened ? null : 'admin',
  'closing': open && !reopened
      ? null
      : {
          'sold': 150,
          'cash': 50,
          'confirmedTransfers': 100,
          'pendingTransfers': 0,
          'debt': 0,
          'pendingCancellation': 0,
          'cancelled': 0,
          'notDelivered': 0,
        },
};

Map<String, dynamic> historyFixture() => {
  'id': '11111111-1111-1111-1111-111111111111',
  'paidAtUtc': null,
  'payments': [
    {
      'id': 'abono',
      'kind': 'Debt',
      'method': 'Transfer',
      'status': 'Registered',
      'amount': 50,
      'receivedAmount': null,
      'changeAmount': null,
      'registeredAtUtc': '2026-11-27T13:00:00Z',
      'registeredByUserId': 'emisor',
      'resolvedAtUtc': null,
      'resolvedByUserId': null,
      'rejectionReason': null,
    },
  ],
};
