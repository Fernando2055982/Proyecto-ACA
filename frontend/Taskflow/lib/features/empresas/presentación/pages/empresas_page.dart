import 'package:flutter/material.dart';
import 'package:taskflow_front/core/api/api_list_page.dart';

class EmpresasPage extends StatelessWidget {
  const EmpresasPage({super.key});

  @override
  Widget build(BuildContext context) => ApiListPage(
    title: 'Empresas',
    endpoint: '/empresas',
    label: (row) => row['nombre'] as String,
    description: (row) => row['rol']?.toString() ?? '',
  );
}
