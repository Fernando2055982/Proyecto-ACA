import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:taskflow_front/core/config/app_config.dart';
import 'package:taskflow_front/core/cons/api_constants.dart';
import 'package:taskflow_front/core/models/respuesta.dart';
import 'package:taskflow_front/features/dashboard/data/models/dashboard_models.dart';

class TableroRemoteDataSource {
  final http.Client client;
  final FlutterSecureStorage storage;

  TableroRemoteDataSource({required this.client, required this.storage});

  Future<String?> _token() => storage.read(key: 'auth_token');

  Future<Map<String, String>> _headers() async {
    final token = await _token();
    return {
      if (token != null)
        ApiConstants.headerAuthorization:
            '${ApiConstants.bearerPrefix} $token',
      ApiConstants.headerContentType: ApiConstants.contentTypeJson,
    };
  }

  Future<List<TableroModel>> listar() async {
    final response = await client
        .get(
          Uri.parse('${AppConfig.apiBaseUrl}/tableros'),
          headers: await _headers(),
        )
        .timeout(AppConfig.requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .map((e) => TableroModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw AppException('Error al listar tableros', response.statusCode);
  }

  Future<TableroModel> obtener(String id) async {
    final response = await client
        .get(
          Uri.parse('${AppConfig.apiBaseUrl}/tableros/$id'),
          headers: await _headers(),
        )
        .timeout(AppConfig.requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return TableroModel.fromJson(jsonDecode(response.body));
    }
    throw AppException('Error al obtener tablero', response.statusCode);
  }

  Future<List<EstadoModel>> estados(String tableroId) async {
    final response = await client
        .get(
          Uri.parse('${AppConfig.apiBaseUrl}/tableros/$tableroId/estados'),
          headers: await _headers(),
        )
        .timeout(AppConfig.requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .map((e) => EstadoModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw AppException('Error al obtener estados', response.statusCode);
  }

  Future<List<TareaModel>> tareas(String tableroId) async {
    final response = await client
        .get(
          Uri.parse('${AppConfig.apiBaseUrl}/tableros/$tableroId/tareas'),
          headers: await _headers(),
        )
        .timeout(AppConfig.requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .map((e) => TareaModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw AppException('Error al obtener tareas', response.statusCode);
  }
}
