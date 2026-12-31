import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/core/models/respuesta.dart';
import 'package:taskflow_front/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:taskflow_front/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({required this.remote});

  final AuthRemoteDataSource remote;

  @override
  Future<ApiResponse<UsuarioEntity>> login(
    String email,
    String password,
  ) async {
    try {
      final response = await remote.login(email, password);
      await remote.saveToken(response.token);
      return ApiResponse.ok(response.usuario.toEntity());
    } catch (e) {
      return ApiResponse.error(e.toString());
    }
  }

  @override
  Future<ApiResponse<void>> logout() async {
    try {
      if (await getToken() != null) await remote.logout();
      return ApiResponse.ok(null);
    } finally {
      await remote.deleteToken();
    }
  }

  @override
  Future<ApiResponse<UsuarioEntity?>> getSession() async {
    if (await getToken() == null) return ApiResponse.ok(null);
    try {
      final usuario = await remote.me();
      return ApiResponse.ok(usuario.toEntity());
    } on AppException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403)
        await remote.deleteToken();
      return ApiResponse.error(e.message);
    }
  }

  @override
  Future<String?> getToken() => remote.getToken();
}
