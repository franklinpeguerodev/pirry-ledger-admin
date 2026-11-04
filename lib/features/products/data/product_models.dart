class Product {
  const Product({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    required this.isActive,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        description: json['description'] as String?,
        price: (json['price'] as num).toDouble(),
        isActive: json['isActive'] as bool? ?? false,
      );

  final String id;
  final String name;
  final String? description;
  final double price;
  final bool isActive;
}