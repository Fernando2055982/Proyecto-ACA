import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:taskflow_front/main.dart';

void main() {
  testWidgets('inicia sesión, crea una tarea y refresca el tablero', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    const empresa = '000000000000000000000065';
    const tablero = '0000000000000000000000c9';
    const estado = '00000000000000000000012d';
    final tasks = <Map<String, dynamic>>[];
    final client = MockClient((request) async {
      final uri = request.url;
      dynamic data;
      var status = 200;
      if (uri.path == '/api/login') {
        expect(request.method, 'POST');
        expect(jsonDecode(request.body)['email'], 'admin.andina@taskflow.test');
        data = {
          'token': 'token-de-prueba',
          'usuario': {
            'id': 'admin',
            'email': 'admin.andina@taskflow.test',
            'nombre': 'Admin Andina',
            'superadmin': false,
            'empresas': [
              {'id': empresa, 'nombre': 'Andina', 'rol': 'ADMIN_EMPRESA'},
            ],
          },
        };
      } else {
        expect(request.headers['authorization'], 'Bearer token-de-prueba');
        expect(request.headers['x-empresa-id'], empresa);
        switch (uri.path) {
          case '/api/tableros':
            data = {
              'data': [
                {
                  'id': tablero,
                  'nombre': 'Kanban Andina',
                  'empresa_id': empresa,
                  'estados': [
                    {'id': estado, 'nombre': 'Pendiente', 'tipo': 'TODO'},
                  ],
                },
              ],
              'last_page': 1,
            };
          case '/api/tareas':
            if (request.method == 'POST') {
              final body = jsonDecode(request.body) as Map<String, dynamic>;
              expect(body['tablero_id'], tablero);
              tasks.add({
                'id': 'task',
                'estado_id': estado,
                'prioridad': 'MEDIUM',
                ...body,
              });
              data = tasks.single;
              status = 201;
            } else {
              expect(uri.queryParameters['tablero_id'], tablero);
              data = {'data': tasks, 'last_page': 1};
            }
          default:
            fail('Ruta inesperada: $uri');
        }
      }
      return http.Response(
        jsonEncode({'success': true, 'data': data}),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    await tester.pumpWidget(TaskFlowApp(client: client));
    await tester.pumpAndSettle();
    final inputs = find.byType(TextFormField);
    await tester.enterText(inputs.at(0), 'admin.andina@taskflow.test');
    await tester.enterText(inputs.at(1), 'clave-de-prueba');
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kanban Andina'));
    await tester.pumpAndSettle();
    expect(find.text('Pendiente'), findsOneWidget);
    await tester.tap(find.text('Nueva tarea'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Validación web');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Validación web'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    tasks.single['titulo'] = 'Tarea actualizada en el servidor';
    await tester.tap(find.byTooltip('Actualizar tablero'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Tarea actualizada en el servidor'), findsOneWidget);
  });
}
