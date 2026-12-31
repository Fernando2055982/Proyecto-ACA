import 'package:flutter/material.dart';
import 'package:taskflow_front/core/api/api_list_page.dart';

class NotificacionesPage extends StatelessWidget {
  const NotificacionesPage({super.key});

  @override
  Widget build(BuildContext context) => ApiListPage(
    title: 'Notificaciones',
    endpoint: '/notificaciones',
    label: (row) => (row['tipo_notificacion'] as String).replaceAll('_', ' '),
    description: (row) => row['creado_en'] as String? ?? '',
  );
}
