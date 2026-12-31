import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:taskflow_front/core/api/taskflow_api.dart';
import 'package:taskflow_front/core/models/respuesta.dart';
import 'package:taskflow_front/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:taskflow_front/features/dashboard/data/datasources/tablero_remote_datasource.dart';

void main() {
  const live = bool.fromEnvironment('TASKFLOW_LIVE_TEST');
  test(
    'cliente Flutter contra Laravel y MySQL de pruebas',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final client = http.Client();
      addTearDown(client.close);
      const base = String.fromEnvironment('API_BASE_URL');
      final health = await client.get(Uri.parse('$base/salud'));
      expect(health.statusCode, 200);
      expect(health.body, contains('"pruebas":true'));

      final password = File('../../backend/.env')
          .readAsLinesSync()
          .firstWhere((line) => line.startsWith('TASKFLOW_DEMO_PASSWORD='))
          .split('=')
          .skip(1)
          .join('=')
          .replaceAll(RegExp('^["\']|["\']\$'), '');
      final api = TaskFlowApi(client, const FlutterSecureStorage());
      final auth = AuthRemoteDataSource(api);
      final invalid = auth.login(
        'admin.andina@taskflow.test',
        'clave-invalida',
      );
      await expectLater(
        invalid,
        throwsA(isA<AppException>().having((e) => e.statusCode, 'HTTP', 422)),
      );
      final costa = await auth.login('admin.costa@taskflow.test', password);
      final andina = await auth.login('admin.andina@taskflow.test', password);
      await auth.saveToken(andina.token);
      addTearDown(() async {
        await auth.saveToken(costa.token);
        await auth.logout();
        await auth.deleteToken();
      });
      api.empresaId = andina.usuario.empresas.single.id;
      final boards = TableroRemoteDataSource(api);
      final board = (await boards.listar()).first;
      final states = await boards.estados(board.id);
      final pending = states.firstWhere((s) => s.tipo == 'TODO');
      final doing = states.firstWhere((s) => s.tipo == 'DOING');
      final task =
          await api.request(
                '/tareas',
                method: 'POST',
                body: {
                  'tablero_id': board.id,
                  'titulo': 'Validación Flutter API',
                  'prioridad': 'HIGH',
                },
              )
              as Json;
      final id = task['id'] as String;
      expect(task['estado_id'], pending.id);
      expect(
        (await boards.tareas(
          board.id,
        )).any((t) => t.id == id && t.prioridad == 3),
        isTrue,
      );
      await api.request(
        '/tareas/$id',
        method: 'PATCH',
        body: {'titulo': 'Validación Flutter actualizada'},
      );
      await api.request(
        '/tareas/$id/estado',
        method: 'PATCH',
        body: {'estado_id': doing.id},
      );
      await api.request(
        '/tareas/$id/comentarios',
        method: 'POST',
        body: {'texto': 'Revisión de integración'},
      );
      final history = await api.list('/tareas/$id/historial');
      expect(
        history.map((event) => event['evento']),
        containsAll(['task.created', 'task.updated', 'task.commented']),
      );
      expect(await api.list('/usuarios'), isNotEmpty);
      expect(await api.list('/empresas'), isNotEmpty);
      await api.list('/notificaciones');
      api.empresaId = costa.usuario.empresas.single.id;
      await expectLater(
        api.list('/tareas'),
        throwsA(isA<AppException>().having((e) => e.statusCode, 'HTTP', 403)),
      );
      api.empresaId = andina.usuario.empresas.single.id;
      await api.request('/tareas/$id', method: 'DELETE');
      await auth.logout();
      await expectLater(
        auth.me(),
        throwsA(isA<AppException>().having((e) => e.statusCode, 'HTTP', 401)),
      );
    },
    skip:
        live ? false : 'Activa TASKFLOW_LIVE_TEST y apunta a la base aislada.',
  );
}
