import 'package:taskflow_front/core/models/entidades.dart';

class UsuarioModel {
  final String id;
  final String email;
  final String nombre;
  final String rol;
  final bool activo;
  final List<({String id, String nombre, String rol})> empresas;

  const UsuarioModel({
    required this.id,
    required this.email,
    required this.nombre,
    required this.rol,
    required this.activo,
    this.empresas = const [],
  });

  factory UsuarioModel.fromJson(Map<String, dynamic> json) => UsuarioModel(
    id: json['id'] as String,
    email: json['email'] as String,
    nombre: json['nombre'] as String,
    rol:
        json['superadmin'] == true
            ? 'super_admin'
            : (json['empresas'] as List).any((e) => e['rol'] == 'ADMIN_EMPRESA')
            ? 'admin'
            : 'colaborador',
    activo: json['activo'] as bool? ?? true,
    empresas:
        (json['empresas'] as List)
            .map(
              (e) => (
                id: e['id'] as String,
                nombre: e['nombre'] as String,
                rol: e['rol'] as String,
              ),
            )
            .toList(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'nombre': nombre,
    'rol': rol,
    'activo': activo,
  };

  UsuarioEntity toEntity() => UsuarioEntity(
    id: id,
    email: email,
    nombre: nombre,
    rol: rol,
    activo: activo,
    empresas: empresas,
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
