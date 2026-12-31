import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:taskflow_front/main.dart';

void main() {
  testWidgets('inicia sesión y carga los tableros', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    const empresa = '000000000000000000000065';
    const tablero = '0000000000000000000000c9';
    const estado = '00000000000000000000012d';
    final client = MockClient((request) async {
      final uri = request.url;
      dynamic data;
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
          default:
            fail('Ruta inesperada: $uri');
        }
      }
      return http.Response(
        jsonEncode({'success': true, 'data': data}),
        200,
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
    expect(find.text('Kanban Andina'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
