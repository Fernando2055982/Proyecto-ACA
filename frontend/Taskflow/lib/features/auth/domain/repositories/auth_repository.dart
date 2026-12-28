import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/core/models/respuesta.dart';

abstract class AuthRepository {
  Future<ApiResponse<UsuarioEntity>> login(String email, String password);
  Future<ApiResponse<void>> logout();
  Future<ApiResponse<UsuarioEntity?>> getSession();
  Future<String?> getToken();
}
