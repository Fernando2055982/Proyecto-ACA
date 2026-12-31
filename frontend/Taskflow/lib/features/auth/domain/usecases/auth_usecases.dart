import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:taskflow_front/features/auth/domain/entities/auth_result.dart';
import 'package:taskflow_front/features/auth/domain/repositories/auth_repository.dart';

class LoginUseCase {
  final AuthRepository repository;

  LoginUseCase(this.repository);

  Future<AuthResult> call(String email, String password) async {
    final result = await repository.login(email, password);
    if (result.ok && result.data != null) {
      return AuthResult.ok(result.data!, empresas: (repository as AuthRepositoryImpl).empresas);
    }
    return AuthResult.error(result.error ?? 'Credenciales inválidas');
  }
}

class ObtenerSesionUseCase {
  final AuthRepository repository;

  ObtenerSesionUseCase(this.repository);

  Future<AuthResult> call() async {
    final result = await repository.getSession();
    if (result.ok) {
      if (result.data != null) {
        return AuthResult.ok(result.data!, empresas: (repository as AuthRepositoryImpl).empresas);
      }
      return AuthResult.error('Sin sesión activa');
    }
    return AuthResult.error(result.error ?? 'Error al cargar sesión');
  }
}

class CerrarSesionUseCase {
  final AuthRepository repository;

  CerrarSesionUseCase(this.repository);

  Future<void> call() => repository.logout();
}
