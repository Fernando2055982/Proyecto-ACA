import 'dart:convert';
import 'package:taskflow_front/core/models/entidades.dart';

class UsuarioModel {
  final String id;
  final String email;
  final String nombre;
  final String rol;
  final bool activo;
  final bool superadmin;
  final List<Map<String, dynamic>> empresas;

  const UsuarioModel({
    required this.id,
    required this.email,
    required this.nombre,
    required this.rol,
    required this.activo,
    this.superadmin = false,
    this.empresas = const [],
  });

  factory UsuarioModel.fromJson(Map<String, dynamic> json) {
    final superadmin = json['superadmin'] as bool? ?? false;
    final empresasRaw = json['empresas'] as List<dynamic>? ?? [];
    return UsuarioModel(
      id: json['id'] as String,
      email: json['email'] as String,
      nombre: json['nombre'] as String,
      rol: superadmin ? 'super_admin' : (empresasRaw.isNotEmpty ? empresasRaw.first['rol'] as String? ?? 'colaborador' : 'colaborador'),
      activo: true,
      superadmin: superadmin,
      empresas: empresasRaw.cast<Map<String, dynamic>>(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'nombre': nombre,
        'rol': rol,
        'activo': activo,
        'superadmin': superadmin,
        'empresas': empresas,
      };

  UsuarioEntity toEntity() => UsuarioEntity(
        id: id,
        email: email,
        nombre: nombre,
        rol: rol,
        activo: activo,
      );
}

class LoginRequest {
  final String email;
  final String password;

  const LoginRequest({required this.email, required this.password});

  Map<String, dynamic> toJson() => {'email': email, 'password': password};
}

class LoginResponse {
  final String token;
  final UsuarioModel usuario;

  const LoginResponse({required this.token, required this.usuario});

  factory LoginResponse.fromJson(Map<String, dynamic> json) => LoginResponse(
        token: json['token'] as String,
        usuario: UsuarioModel.fromJson(json['usuario'] as Map<String, dynamic>),
      );
}
