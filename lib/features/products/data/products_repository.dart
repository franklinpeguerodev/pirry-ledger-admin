import 'package:pirry_ledger_core/core/http/api_client.dart';
import 'product_models.dart';

class ProductsRepository {
  ProductsRepository(this._client);

  final ApiClient _client;

  Future<List<Product>> list() async {
    final data = await _client.get('/api/billing/products');
    return (data as List<dynamic>)
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Product> create({
    required String name,
    String? description,
    required double price,
  }) async {
    final data = await _client.post(
      '/api/admin/products',
      body: {'name': name, 'description': description, 'price': price},
    );
    return Product.fromJson(data as Map<String, dynamic>);
  }

  Future<Product> update({
    required String id,
    required String name,
    String? description,
    required double price,
  }) async {
    final data = await _client.put(
      '/api/admin/products/$id',
      body: {'name': name, 'description': description, 'price': price},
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