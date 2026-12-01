import 'package:pirry_ledger_core/core/http/api_client.dart';
import 'branch_models.dart';

class BranchesRepository {
  BranchesRepository(this._client);

  final ApiClient _client;

  Future<List<Branch>> list() async {
    final data = await _client.get('/api/admin/branches');
    return (data as List<dynamic>)
        .map((e) => Branch.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Branch> create({required String name, required String address}) async {
    final data = await _client.post(
      '/api/admin/branches',
      body: {'name': name, 'address': address},
    );
    return Branch.fromJson(data as Map<String, dynamic>);
  }

  Future<Branch> update({
    required String id,
    required String name,
    required String address,
    required bool active,
  }) async {
    final data = await _client.put(
      '/api/admin/branches/$id',
      body: {'name': name, 'address': address, 'active': active},
    );
    return Branch.fromJson(data as Map<String, dynamic>);
  }
}
