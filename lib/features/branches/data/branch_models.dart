class Branch {
  const Branch({
    required this.id,
    required this.name,
    required this.address,
    required this.isAll,
    required this.active,
  });

  factory Branch.fromJson(Map<String, dynamic> json) => Branch(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        address: json['address'] as String? ?? '',
        isAll: json['isAll'] as bool? ?? false,
        active: json['active'] as bool? ?? false,
      );

  final String id;
  final String name;
  final String address;
  final bool isAll;
  final bool active;
}
