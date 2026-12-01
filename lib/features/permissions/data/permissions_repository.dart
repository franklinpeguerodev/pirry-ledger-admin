import 'package:pirry_ledger_core/core/http/api_client.dart';
import 'permission_models.dart';

class PermissionsRepository {
  PermissionsRepository(this._client);

  final ApiClient _client;

  Future<List<PermissionRequest>> pending() async {
    final data = await _client.get('/api/permissions/requests/pending');
    return (data as List<dynamic>)
        .map((e) => PermissionRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<PermissionRequest>> mine() async {
    final data = await _client.get('/api/permissions/requests/mine');
    return (data as List<dynamic>)
        .map((e) => PermissionRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<String> create(String requestedPermission) async {
    final data = await _client.post(
      '/api/permissions/requests',
      body: {'requestedPermission': requestedPermission},
    );
    return data['id'] as String;
  }

  Future<void> approve(String id) async {
    await _client.post('/api/permissions/requests/$id/approve');
  }

  Future<void> reject(String id, String reason) async {
    await _client.post(
      '/api/permissions/requests/$id/reject',
      body: {'reason': reason},
    );
  }
}
