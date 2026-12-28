import 'package:taskflow_front/core/models/entidades.dart';

class AuthResult {
  final bool ok;
  final UsuarioEntity? usuario;
  final String? error;

  const AuthResult._({required this.ok, this.usuario, this.error});

  factory AuthResult.ok(UsuarioEntity usuario) =>
      AuthResult._(ok: true, usuario: usuario);
  factory AuthResult.error(String error) =>
      AuthResult._(ok: false, error: error);
}
