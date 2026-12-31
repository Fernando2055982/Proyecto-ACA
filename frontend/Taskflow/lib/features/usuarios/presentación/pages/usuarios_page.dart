import 'package:flutter/material.dart';
import 'package:taskflow_front/core/api/api_list_page.dart';

class UsuariosPage extends StatelessWidget {
  const UsuariosPage({super.key});

  @override
  Widget build(BuildContext context) => ApiListPage(
    title: 'Usuarios',
    endpoint: '/usuarios',
    label: (row) => row['nombre'] as String,
    description: (row) => "${row['email']} · ${row['rol']}",
  );
}
