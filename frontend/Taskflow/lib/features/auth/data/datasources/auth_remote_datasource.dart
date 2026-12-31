import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:taskflow_front/core/config/app_config.dart';
import 'package:taskflow_front/core/cons/api_constants.dart';
import 'package:taskflow_front/core/models/respuesta.dart';
import 'package:taskflow_front/features/auth/data/models/auth_models.dart';

class AuthRemoteDataSource {
  final http.Client client;
  final FlutterSecureStorage storage;
  String? empresaId;

  AuthRemoteDataSource({required this.client, required this.storage});

  void setEmpresaId(String? id) => empresaId = id;

  Map<String, String> _headers(String? token) => {
    if (token != null) ApiConstants.headerAuthorization: '${ApiConstants.bearerPrefix} $token',
    ApiConstants.headerContentType: ApiConstants.contentTypeJson,
    if (empresaId != null) 'X-Empresa-Id': empresaId!,
  };

  Future<LoginResponse> login(String email, String password) async {
    final response = await client
        .post(
          Uri.parse('${AppConfig.apiBaseUrl}${ApiConstants.loginEndpoint}'),
          headers: {ApiConstants.headerContentType: ApiConstants.contentTypeJson},
          body: '{"email":"$email","password":"$password"}',
        )
        .timeout(AppConfig.requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final data = body['data'] as Map<String, dynamic>;
      return LoginResponse.fromJson(data);
    }

    throw AppException(
      (jsonDecode(response.body) as Map<String, dynamic>?)?['message'] ?? 'Error al iniciar sesión',
      response.statusCode,
    );
  }

  Future<UsuarioModel> me(String token) async {
    final response = await client
        .get(
          Uri.parse('${AppConfig.apiBaseUrl}${ApiConstants.meEndpoint}'),
          headers: _headers(token),
        )
        .timeout(AppConfig.requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final data = body['data'] as Map<String, dynamic>;
      return UsuarioModel.fromJson(data);
    }

    throw AppException('Error al obtener perfil', response.statusCode);
  }

  Future<void> logout(String token) async {
    await client.post(
      Uri.parse('${AppConfig.apiBaseUrl}${ApiConstants.logoutEndpoint}'),
      headers: _headers(token),
    ).timeout(AppConfig.requestTimeout);
  }

  Future<String?> getToken() => storage.read(key: 'auth_token');
  Future<void> saveToken(String token) => storage.write(key: 'auth_token', value: token);
  Future<void> deleteToken() => storage.delete(key: 'auth_token');
}
