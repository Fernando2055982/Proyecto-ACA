import 'package:taskflow_front/core/api/taskflow_api.dart';
import 'package:taskflow_front/features/auth/data/models/auth_models.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this.api);

  final TaskFlowApi api;

  Future<LoginResponse> login(String email, String password) async {
    final data = await api.request(
      '/login',
      method: 'POST',
      authenticated: false,
      body: LoginRequest(email: email, password: password).toJson(),
    );
    return LoginResponse.fromJson(data as Json);
  }

  Future<UsuarioModel> me() async =>
      UsuarioModel.fromJson(await api.request('/me') as Json);

  Future<void> logout() async {
    await api.request('/logout', method: 'POST');
  }

  Future<String?> getToken() => api.storage.read(key: 'auth_token');

  Future<void> saveToken(String token) =>
      api.storage.write(key: 'auth_token', value: token);

  Future<void> deleteToken() => api.storage.delete(key: 'auth_token');
}
