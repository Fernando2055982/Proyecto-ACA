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

  AuthRemoteDataSource({required this.client, required this.storage});

  Future<LoginResponse> login(String email, String password) async {
    final request = LoginRequest(email: email, password: password);
    final response = await client
        .post(
          Uri.parse('${AppConfig.apiBaseUrl}${ApiConstants.loginEndpoint}'),
          headers: {
            ApiConstants.headerContentType: ApiConstants.contentTypeJson,
          },
          body: jsonEncode(request.toJson()),
        )
        .timeout(AppConfig.requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return LoginResponse.fromJson(jsonDecode(response.body));
    }

    throw AppException(
      (jsonDecode(response.body) as Map<String, dynamic>?)?['message'] ??
          'Error al iniciar sesión',
      response.statusCode,
    );
  }

  Future<UsuarioModel> me(String token) async {
    final response = await client
        .get(
          Uri.parse('${AppConfig.apiBaseUrl}${ApiConstants.meEndpoint}'),
          headers: {
            ApiConstants.headerAuthorization:
                '${ApiConstants.bearerPrefix} $token',
            ApiConstants.headerContentType: ApiConstants.contentTypeJson,
          },
        )
        .timeout(AppConfig.requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return UsuarioModel.fromJson(jsonDecode(response.body));
    }

    throw AppException('Error al obtener perfil', response.statusCode);
  }

  Future<void> logout(String token) async {
    await client.post(
      Uri.parse('${AppConfig.apiBaseUrl}${ApiConstants.logoutEndpoint}'),
      headers: {
        ApiConstants.headerAuthorization:
            '${ApiConstants.bearerPrefix} $token',
        ApiConstants.headerContentType: ApiConstants.contentTypeJson,
      },
    ).timeout(AppConfig.requestTimeout);
  }

  Future<String?> getToken() => storage.read(key: 'auth_token');

  Future<void> saveToken(String token) =>
      storage.write(key: 'auth_token', value: token);

  Future<void> deleteToken() => storage.delete(key: 'auth_token');
}
