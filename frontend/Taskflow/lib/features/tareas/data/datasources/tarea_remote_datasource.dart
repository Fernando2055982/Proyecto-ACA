import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:taskflow_front/core/config/app_config.dart';
import 'package:taskflow_front/core/cons/api_constants.dart';
import 'package:taskflow_front/core/models/respuesta.dart';
import 'package:taskflow_front/features/dashboard/data/datasources/tablero_remote_datasource.dart';
import 'package:taskflow_front/features/dashboard/data/models/dashboard_models.dart';

class TareaRemoteDataSource {
  final http.Client client;
  final FlutterSecureStorage storage;

  TareaRemoteDataSource({required this.client, required this.storage});

  Future<String?> _token() => storage.read(key: 'auth_token');

  Future<Map<String, String>> _headers() async {
    final token = await _token();
    return {
      if (token != null) ApiConstants.headerAuthorization: '${ApiConstants.bearerPrefix} $token',
      ApiConstants.headerContentType: ApiConstants.contentTypeJson,
      if (EmpresaContext.empresaId != null) 'X-Empresa-Id': EmpresaContext.empresaId!,
    };
  }

  Future<List<TareaModel>> tareas(String tableroId) async {
    final response = await client
        .get(
          Uri.parse('${AppConfig.apiBaseUrl}/tareas?tablero_id=$tableroId'),
          headers: await _headers(),
        )
        .timeout(AppConfig.requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final data = body['data'] as Map<String, dynamic>;
      final items = data['data'] as List<dynamic>? ?? [];
      return items.map((e) => TareaModel.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw AppException('Error al obtener tareas', response.statusCode);
  }

  Future<Map<String, dynamic>> detalleTarea(String tareaId) async {
    final response = await client
        .get(
          Uri.parse('${AppConfig.apiBaseUrl}/tareas/$tareaId'),
          headers: await _headers(),
        )
        .timeout(AppConfig.requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      return body['data'] as Map<String, dynamic>;
    }
    throw AppException(_errorMessage(response.body, 'Error al obtener tarea'), response.statusCode);
  }

  Future<TareaModel> crearTarea({
    required String tableroId,
    required String titulo,
    String? descripcion,
    String? prioridad,
    DateTime? fechaInicio,
    DateTime? fechaLimite,
  }) async {
    final response = await client.post(
      Uri.parse('${AppConfig.apiBaseUrl}/tareas'),
      headers: await _headers(),
      body: jsonEncode({
        'tablero_id': tableroId,
        'titulo': titulo,
        if (descripcion != null) 'descripcion': descripcion,
        if (prioridad != null) 'prioridad': prioridad,
        if (fechaInicio != null) 'fecha_inicio': fechaInicio.toUtc().toIso8601String(),
        if (fechaLimite != null) 'fecha_limite': fechaLimite.toUtc().toIso8601String(),
      }),
    ).timeout(AppConfig.requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final data = body['data'] as Map<String, dynamic>;
      return TareaModel.fromJson(data);
    }
    throw AppException('Error al crear tarea', response.statusCode);
  }

  Future<TareaModel> actualizarTarea({
    required String tareaId,
    String? titulo,
    String? descripcion,
    String? prioridad,
    DateTime? fechaInicio,
    DateTime? fechaLimite,
  }) async {
    final body = <String, dynamic>{};
    if (titulo != null) body['titulo'] = titulo;
    if (descripcion != null) body['descripcion'] = descripcion;
    if (prioridad != null) body['prioridad'] = prioridad;
    if (fechaInicio != null) body['fecha_inicio'] = fechaInicio.toUtc().toIso8601String();
    if (fechaLimite != null) body['fecha_limite'] = fechaLimite.toUtc().toIso8601String();

    final response = await client.patch(
      Uri.parse('${AppConfig.apiBaseUrl}/tareas/$tareaId'),
      headers: await _headers(),
      body: jsonEncode(body),
    ).timeout(AppConfig.requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return TareaModel.fromJson(data['data'] as Map<String, dynamic>);
    }
    throw AppException('Error al actualizar tarea', response.statusCode);
  }

  Future<void> cambiarEstado(String tareaId, String estadoId) async {
    final response = await client.patch(
      Uri.parse('${AppConfig.apiBaseUrl}/tareas/$tareaId/estado'),
      headers: await _headers(),
      body: jsonEncode({'estado_id': estadoId}),
    ).timeout(AppConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AppException(_errorMessage(response.body, 'Error al cambiar estado'), response.statusCode);
    }
  }

  String _errorMessage(String body, String fallback) {
    try {
      final decoded = jsonDecode(body) as Map<String, dynamic>?;
      final errors = decoded?['errors'] as Map<String, dynamic>?;
      if (errors != null && errors.values.isNotEmpty) {
        return (errors.values.first as List<dynamic>).first.toString();
      }
      final msg = decoded?['message'] as String?;
      if (msg != null && msg.isNotEmpty) return msg;
    } catch (_) {}
    return fallback;
  }

  Future<void> asignarTarea(String tareaId, String usuarioId) async {
    final response = await client.post(
      Uri.parse('${AppConfig.apiBaseUrl}/tareas/$tareaId/asignaciones'),
      headers: await _headers(),
      body: jsonEncode({'usuario_id': usuarioId}),
    ).timeout(AppConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AppException(_errorMessage(response.body, 'Error al asignar tarea'), response.statusCode);
    }
  }

  Future<void> comentarTarea(String tareaId, String texto) async {
    final response = await client.post(
      Uri.parse('${AppConfig.apiBaseUrl}/tareas/$tareaId/comentarios'),
      headers: await _headers(),
      body: jsonEncode({'texto': texto}),
    ).timeout(AppConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AppException(_errorMessage(response.body, 'Error al agregar comentario'), response.statusCode);
    }
  }

  Future<List<Map<String, dynamic>>> obtenerHistorial(String tareaId) async {
    final response = await client.get(
      Uri.parse('${AppConfig.apiBaseUrl}/tareas/$tareaId/historial'),
      headers: await _headers(),
    ).timeout(AppConfig.requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final data = body['data'] as Map<String, dynamic>;
      final items = data['data'] as List<dynamic>? ?? [];
      return items.cast<Map<String, dynamic>>();
    }
    throw AppException('Error al obtener historial', response.statusCode);
  }

  Future<void> archivarTarea(String tareaId) async {
    final response = await client.delete(
      Uri.parse('${AppConfig.apiBaseUrl}/tareas/$tareaId'),
      headers: await _headers(),
    ).timeout(AppConfig.requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AppException(_errorMessage(response.body, 'Error al archivar tarea'), response.statusCode);
    }
  }
}
