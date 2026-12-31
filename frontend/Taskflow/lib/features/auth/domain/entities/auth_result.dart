import 'package:taskflow_front/core/models/entidades.dart';

class AuthResult {
  final bool ok;
  final UsuarioEntity? usuario;
  final List<Map<String, dynamic>> empresas;
  final String? error;

  const AuthResult._({
    required this.ok,
    this.usuario,
    this.empresas = const [],
    this.error,
  });

  factory AuthResult.ok(UsuarioEntity usuario, {List<Map<String, dynamic>> empresas = const []}) =>
      AuthResult._(ok: true, usuario: usuario, empresas: empresas);
  factory AuthResult.error(String error) =>
      AuthResult._(ok: false, error: error);
}

