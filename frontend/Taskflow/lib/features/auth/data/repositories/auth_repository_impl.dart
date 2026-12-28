import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/core/models/respuesta.dart';
import 'package:taskflow_front/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:taskflow_front/features/auth/data/models/auth_models.dart';
import 'package:taskflow_front/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remote;
  final FlutterSecureStorage storage;

  AuthRepositoryImpl({required this.remote, required this.storage});

  @override
  Future<ApiResponse<UsuarioEntity>> login(
    String email,
    String password,
  ) async {
    // Credenciales demo para desarrollo sin backend
    final demo = _demoLogin(email, password);
    if (demo != null) {
      await remote.saveToken('demo-token-${demo.id}');
      return ApiResponse.ok(demo);
    }

    try {
      final response = await remote.login(email, password);
      await remote.saveToken(response.token);
      return ApiResponse.ok(response.usuario.toEntity());
    } on AppException catch (e) {
      return ApiResponse.error(e.message);
    } catch (e) {
      return ApiResponse.error(e.toString());
    }
  }

  UsuarioEntity? _demoLogin(String email, String password) {
    const users = {
      'admin@taskflow.com': ('super_admin', 'Super Administrador', 'admin123'),
      'admin@empresa.com': ('admin', 'Administrador Empresa', 'admin123'),
      'colaborador@empresa.com': ('colaborador', 'Colaborador', 'colaborador123'),
    };
    final entry = users[email.trim().toLowerCase()];
    if (entry == null) return null;
    if (entry.$3 != password) return null;
    return UsuarioEntity(
      id: 'demo-${entry.$1}',
      email: email.trim().toLowerCase(),
      nombre: entry.$2,
      rol: entry.$1,
      activo: true,
    );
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
      return ApiResponse.ok(usuario.toEntity());
    } catch (e) {
      await remote.deleteToken();
      return ApiResponse.error(e.toString());
    }
  }

  @override
  Future<String?> getToken() => remote.getToken();
}
