class PermissionRequest {
  const PermissionRequest({
    required this.id,
    required this.requesterId,
    required this.requestedPermission,
    required this.state,
    this.approverId,
    this.rejectionReason,
    required this.createdAtUtc,
    this.approvedAtUtc,
    this.appliedAtUtc,
    this.rejectedAtUtc,
  });

  factory PermissionRequest.fromJson(Map<String, dynamic> json) =>
      PermissionRequest(
        id: json['id'] as String,
        requesterId: json['requesterId'] as String,
        requestedPermission: json['requestedPermission'] as String? ?? '',
        state: json['state'] as String? ?? '',
        approverId: json['approverId'] as String?,
        rejectionReason: json['rejectionReason'] as String?,
        createdAtUtc: DateTime.parse(json['createdAtUtc'] as String),
        approvedAtUtc: json['approvedAtUtc'] == null
            ? null
            : DateTime.parse(json['approvedAtUtc'] as String),
        appliedAtUtc: json['appliedAtUtc'] == null
            ? null
            : DateTime.parse(json['appliedAtUtc'] as String),
        rejectedAtUtc: json['rejectedAtUtc'] == null
            ? null
            : DateTime.parse(json['rejectedAtUtc'] as String),
      );

  final String id;
  final String requesterId;
  final String requestedPermission;
  final String state;
  final String? approverId;
  final String? rejectionReason;
  final DateTime createdAtUtc;
  final DateTime? approvedAtUtc;
  final DateTime? appliedAtUtc;
  final DateTime? rejectedAtUtc;

  bool get isPending => state == 'Pending';
  String? get cancellationInvoiceId => RegExp(
    r'^CancelInvoice:([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})$',
  ).firstMatch(requestedPermission)?.group(1);
}
