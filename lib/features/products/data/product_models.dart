class Product {
  const Product({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    required this.isActive,
    this.imageKey,
    this.imageVersion,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        description: json['description'] as String?,
        price: (json['price'] as num).toDouble(),
        isActive: json['isActive'] as bool? ?? false,
        imageKey: json['imageKey'] as String?,
        imageVersion: json['imageVersion'] as String?,
      );

  final String id;
  final String name;
  final String? description;
  final double price;
  final bool isActive;

  /// La clave de la foto en el bucket. `null` cuando el producto no tiene
  /// foto (ADR 015).
  final String? imageKey;

  /// El sha256 de la foto guardada. Sirve para saber si la copia local
  /// esta al dia.
  final String? imageVersion;
}