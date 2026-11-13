import 'package:pirry_ledger_core/core/http/api_client.dart';

import 'product_models.dart';

class ProductsRepository {
  ProductsRepository(this._client);

  final ApiClient _client;

  Future<List<ProductCategory>> listCategories() async {
    final data = await _client.get('/api/billing/categories');
    return (data as List<dynamic>)
        .map((item) => ProductCategory.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<Product>> list() async {
    final data = await _client.get('/api/billing/products');
    return (data as List<dynamic>)
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveCategory(String name, {String? id}) async {
    const path = '/api/admin/categories';
    final body = {'name': name};
    if (id == null) {
      await _client.post(path, body: body);
    } else {
      await _client.put('$path/$id', body: body);
    }
  }

  Future<void> saveSubcategory(
    String categoryId,
    String name, {
    String? id,
  }) async {
    final path = '/api/admin/categories/$categoryId/subcategories';
    final body = {'name': name};
    if (id == null) {
      await _client.post(path, body: body);
    } else {
      await _client.put('$path/$id', body: body);
    }
  }

  Future<Product> create({
    required String name,
    required String description,
    required double price,
    required String? subcategoryId,
  }) async {
    final data = await _client.post(
      '/api/admin/products',
      body: {
        'name': name,
        'description': description,
        'price': price,
        'subcategoryId': subcategoryId,
      },
    );
    return Product.fromJson(data as Map<String, dynamic>);
  }

  Future<Product> update({
    required String id,
    required String name,
    required String description,
    required double price,
    required String? subcategoryId,
  }) async {
    final data = await _client.put(
      '/api/admin/products/$id',
      body: {
        'name': name,
        'description': description,
        'price': price,
        'subcategoryId': subcategoryId,
      },
    );
    return Product.fromJson(data as Map<String, dynamic>);
  }

  Future<Product> setActive(String id, bool isActive) async {
    final data = await _client.post(
      '/api/admin/products/$id/active',
      body: {'isActive': isActive},
    );
    return Product.fromJson(data as Map<String, dynamic>);
  }
}
