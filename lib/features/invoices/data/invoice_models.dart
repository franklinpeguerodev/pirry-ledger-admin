class InvoiceItem {
  const InvoiceItem({
    required this.id,
    this.productId,
    required this.name,
    required this.unitPrice,
    required this.quantity,
    required this.lineTotal,
  });

  factory InvoiceItem.fromJson(Map<String, dynamic> json) => InvoiceItem(
    id: json['id'] as String,
    productId: json['productId'] as String?,
    name: json['name'] as String? ?? '',
    unitPrice: (json['unitPrice'] as num).toDouble(),
    quantity: json['quantity'] as int? ?? 0,
    lineTotal: (json['lineTotal'] as num).toDouble(),
  );

  final String id;
  final String? productId;
  final String name;
  final double unitPrice;
  final int quantity;
  final double lineTotal;
}

class InvoicePayment {
  const InvoicePayment({
    required this.id,
    this.resolvedAtUtc,
    this.resolvedByUserId,
    this.rejectionReason,
    required this.kind,
    required this.method,
    required this.status,
    required this.amount,
    this.receivedAmount,
    this.changeAmount,
    required this.registeredAtUtc,
    required this.registeredByUserId,
  });

  factory InvoicePayment.fromJson(Map<String, dynamic> json) => InvoicePayment(
    id: json['id'] as String,
    resolvedAtUtc: json['resolvedAtUtc'] == null
        ? null
        : DateTime.parse(json['resolvedAtUtc'] as String),
    resolvedByUserId: json['resolvedByUserId'] as String?,
    rejectionReason: json['rejectionReason'] as String?,
    kind: json['kind'] as String? ?? '',
    method: json['method'] as String? ?? '',
    status: json['status'] as String? ?? '',
    amount: (json['amount'] as num).toDouble(),
    receivedAmount: json['receivedAmount'] == null
        ? null
        : (json['receivedAmount'] as num).toDouble(),
    changeAmount: json['changeAmount'] == null
        ? null
        : (json['changeAmount'] as num).toDouble(),
    registeredAtUtc: DateTime.parse(json['registeredAtUtc'] as String),
    registeredByUserId: json['registeredByUserId'] as String,
  );

  final String id;
  final DateTime? resolvedAtUtc;
  final String? resolvedByUserId;
  final String? rejectionReason;
  final String kind;
  final String method;
  final String status;
  final double amount;
  final double? receivedAmount;
  final double? changeAmount;
  final DateTime registeredAtUtc;
  final String registeredByUserId;
}

class Invoice {
  const Invoice({
    required this.id,
    this.issuedByUserId,
    this.issuedByUserName,
    this.businessDayId,
    required this.state,
    required this.isDelivery,
    required this.branchId,
    required this.branchName,
    required this.branchAddress,
    required this.issuedAtUtc,
    required this.total,
    required this.paidAmount,
    required this.balance,
    this.debtorName,
    required this.items,
    required this.payments,
  });

  factory Invoice.fromJson(Map<String, dynamic> json) => Invoice(
    id: json['id'] as String,
    issuedByUserId: json['issuedByUserId'] as String?,
    issuedByUserName: json['issuedByUserName'] as String?,
    businessDayId: json['businessDayId'] as String?,
    state: json['state'] as String? ?? '',
    isDelivery: json['isDelivery'] as bool? ?? false,
    branchId: json['branchId'] as String,
    branchName: json['branchName'] as String? ?? '',
    branchAddress: json['branchAddress'] as String? ?? '',
    issuedAtUtc: DateTime.parse(json['issuedAtUtc'] as String),
    total: (json['total'] as num).toDouble(),
    paidAmount: (json['paidAmount'] as num).toDouble(),
    balance: (json['balance'] as num).toDouble(),
    debtorName: json['debtorName'] as String?,
    items: (json['items'] as List<dynamic>? ?? [])
        .map((e) => InvoiceItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    payments: (json['payments'] as List<dynamic>? ?? [])
        .map((e) => InvoicePayment.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  final String id;
  final String? issuedByUserId;
  final String? issuedByUserName;
  final String? businessDayId;
  final String state;
  final bool isDelivery;
  final String branchId;
  final String branchName;
  final String branchAddress;
  final DateTime issuedAtUtc;
  final double total;
  final double paidAmount;
  final double balance;
  final String? debtorName;
  final List<InvoiceItem> items;
  final List<InvoicePayment> payments;
}

class InvoiceEdit {
  const InvoiceEdit({
    required this.id,
    required this.invoiceId,
    required this.editedAtUtc,
    required this.editedByUserId,
    required this.itemCount,
  });

  factory InvoiceEdit.fromJson(Map<String, dynamic> json) => InvoiceEdit(
    id: json['id'] as String,
    invoiceId: json['invoiceId'] as String,
    editedAtUtc: DateTime.parse(json['editedAtUtc'] as String),
    editedByUserId: json['editedByUserId'] as String,
    itemCount: json['itemCount'] as int? ?? 0,
  );

  final String id;
  final String invoiceId;
  final DateTime editedAtUtc;
  final String editedByUserId;
  final int itemCount;
}

class DebtSummary {
  const DebtSummary({
    required this.invoiceId,
    this.branchId,
    this.debtorName,
    this.total,
    this.issuedAtUtc,
    required this.outstandingAmount,
    required this.hasPendingTransfer,
    required this.isSettled,
  });

  factory DebtSummary.fromJson(Map<String, dynamic> json) => DebtSummary(
    invoiceId: json['invoiceId'] as String,
    branchId: json['branchId'] as String?,
    debtorName: json['debtorName'] as String?,
    total: (json['total'] as num?)?.toDouble(),
    issuedAtUtc: json['issuedAtUtc'] == null
        ? null
        : DateTime.parse(json['issuedAtUtc'] as String),
    outstandingAmount: (json['outstandingAmount'] as num).toDouble(),
    hasPendingTransfer: json['hasPendingTransfer'] as bool,
    isSettled: json['isSettled'] as bool,
  );

  final String invoiceId;
  final String? branchId;
  final String? debtorName;
  final double? total;
  final DateTime? issuedAtUtc;
  final double outstandingAmount;
  final bool hasPendingTransfer;
  final bool isSettled;
}
