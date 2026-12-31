import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/core/models/respuesta.dart';
import 'package:taskflow_front/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:taskflow_front/features/auth/data/models/auth_models.dart';
import 'package:taskflow_front/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remote;
  final FlutterSecureStorage storage;
  
  // Store empresas from last login
  List<Map<String, dynamic>> empresas = [];

  AuthRepositoryImpl({required this.remote, required this.storage});

  @override
  Future<ApiResponse<UsuarioEntity>> login(
    String email,
    String password,
  ) async {
    try {
      final response = await remote.login(email, password);
      await remote.saveToken(response.token);
      empresas = response.usuario.empresas;
      return ApiResponse.ok(response.usuario.toEntity());
    } on AppException catch (e) {
      return ApiResponse.error(e.message);
    } catch (e) {
      return ApiResponse.error(e.toString());
    }
  }

  @override
  Future<ApiResponse<void>> logout() async {
    final token = await getToken();
    if (token != null) {
      try {
        await remote.logout(token);
      } catch (_) {}
    }
    await remote.deleteToken();
    return ApiResponse.ok(null);
  }

  @override
  Future<ApiResponse<UsuarioEntity?>> getSession() async {
    final token = await getToken();
    if (token == null) return ApiResponse.ok(null);
    try {
      final usuario = await remote.me(token);
      empresas = usuario.empresas;
      return ApiResponse.ok(usuario.toEntity());
    } catch (e) {
      await remote.deleteToken();
      return ApiResponse.error(e.toString());
    }
  }

  @override
  Future<String?> getToken() => remote.getToken();
}
