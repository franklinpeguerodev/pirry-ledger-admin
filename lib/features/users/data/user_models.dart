class ListedUser {
  const ListedUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.active,
    required this.createdAtUtc,
  });

  factory ListedUser.fromJson(Map<String, dynamic> json) => ListedUser(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        email: json['email'] as String? ?? '',
        role: json['role'] as String? ?? '',
        active: json['active'] as bool? ?? false,
        createdAtUtc: DateTime.parse(json['createdAtUtc'] as String),
      );

  final String id;
  final String name;
  final String email;
  final String role;
  final bool active;
  final DateTime createdAtUtc;

  bool get isAdministrator => role == 'Administrator';
}
