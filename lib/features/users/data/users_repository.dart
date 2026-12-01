import 'package:pirry_ledger_core/core/http/api_client.dart';
import 'user_models.dart';

class UsersRepository {
  UsersRepository(this._client);

  final ApiClient _client;

  Future<List<ListedUser>> list() async {
    final data = await _client.get('/api/admin/users');
    return (data as List<dynamic>)
        .map((e) => ListedUser.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> changeRole(String id, String role) async {
    await _client.post('/api/admin/users/$id/role', body: {'role': role});
  }

  Future<void> deactivate(String id) async {
    await _client.post('/api/admin/users/$id/deactivate');
  }

  Future<void> reactivate(String id) async {
    await _client.post('/api/admin/users/$id/reactivate');
  }

  Future<void> forceReset(String id) async {
    await _client.post('/api/admin/users/$id/force-reset');
  }

  Future<void> createUser({
    required String name,
    required String email,
    required String password,
    required String branchId,
  }) async {
    await _client.post(
      '/api/admin/users',
      body: {
        'name': name,
        'email': email,
        'password': password,
        'branchId': branchId,
      },
    );
  }

  Future<void> unlock(String id) async {
    await _client.post('/api/admin/users/$id/unlock');
  }

  Future<void> assignBranch(String id, String branchId) async {
    await _client.post(
      '/api/admin/users/$id/branch',
      body: {'branchId': branchId},
    );
  }
}
