class ProductCategory {
  const ProductCategory({
    required this.id,
    required this.name,
    required this.subcategories,
  });

  factory ProductCategory.fromJson(Map<String, dynamic> json) =>
      ProductCategory(
        id: json['id'] as String,
        name: json['name'] as String,
        subcategories: (json['subcategories'] as List<dynamic>)
            .map(
              (item) =>
                  ProductSubcategory.fromJson(item as Map<String, dynamic>),
            )
            .toList(),
      );

  final String id;
  final String name;
  final List<ProductSubcategory> subcategories;
}

class ProductSubcategory {
  const ProductSubcategory({required this.id, required this.name});

  factory ProductSubcategory.fromJson(Map<String, dynamic> json) =>
      ProductSubcategory(
        id: json['id'] as String,
        name: json['name'] as String,
      );

  final String id;
  final String name;
}

class Product {
  const Product({
    required this.id,
    required this.name,
    this.description,
    required this.price,
    required this.isActive,
    this.imageKey,
    this.imageVersion,
    this.subcategoryId,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
    description: json['description'] as String?,
    price: (json['price'] as num).toDouble(),
    isActive: json['isActive'] as bool? ?? false,
    imageKey: json['imageKey'] as String?,
    imageVersion: json['imageVersion'] as String?,
    subcategoryId: json['subcategoryId'] as String?,
  );

  final String id;
  final String name;
  final String? description;
  final double price;
  final bool isActive;
  final String? subcategoryId;

  /// La clave de la foto en el bucket. `null` cuando el producto no tiene
  /// foto (ADR 015).
  final String? imageKey;

  /// El sha256 de la foto guardada. Sirve para saber si la copia local
  /// esta al dia.
  final String? imageVersion;
}
