import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:taskflow_front/core/config/app_config.dart';
import 'package:taskflow_front/core/models/respuesta.dart';

typedef Json = Map<String, dynamic>;

class TaskFlowApi {
  TaskFlowApi(this.client, this.storage);

  final http.Client client;
  final FlutterSecureStorage storage;
  String? empresaId;

  Future<dynamic> request(
    String path, {
    String method = 'GET',
    Json? body,
    Map<String, String> query = const {},
    bool authenticated = true,
  }) async {
    final token = authenticated ? await storage.read(key: 'auth_token') : null;
    final uri = Uri.parse(
      '${AppConfig.apiBaseUrl}$path',
    ).replace(queryParameters: query.isEmpty ? null : query);
    final req = http.Request(method, uri);
    req.headers['Accept'] = 'application/json';
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    if (authenticated && empresaId != null)
      req.headers['X-Empresa-Id'] = empresaId!;
    if (body != null) {
      req.headers['Content-Type'] = 'application/json; charset=utf-8';
      req.body = jsonEncode(body);
    }
    try {
      final response = await client
          .send(req)
          .then(http.Response.fromStream)
          .timeout(AppConfig.requestTimeout);
      final decoded =
          response.bodyBytes.isEmpty
              ? null
              : jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final errors = decoded is Json ? decoded['errors'] : null;
        final first =
            errors is Map && errors.isNotEmpty ? errors.values.first : null;
        throw AppException(
          first is List && first.isNotEmpty
              ? first.first.toString()
              : decoded is Json
              ? decoded['message']?.toString() ?? 'La solicitud fue rechazada.'
              : 'La solicitud fue rechazada.',
          response.statusCode,
        );
      }
      return decoded is Json ? decoded['data'] : null;
    } on FormatException {
      throw AppException('La API devolvió una respuesta inválida.');
    }
  }

  Future<List<Json>> list(
    String path, {
    Map<String, String> query = const {},
  }) async {
    final items = <Json>[];
    var page = 1;
    while (true) {
      final payload =
          await request(path, query: {...query, 'page': '$page'}) as Json;
      items.addAll((payload['data'] as List).cast<Json>());
      if (page >= (payload['last_page'] as int)) return items;
      page++;
    }
  }
}
