import 'package:flutter/material.dart';
import 'package:taskflow_front/core/models/entidades.dart';

class TableroPage extends StatelessWidget {
  final String tableroId;

  const TableroPage({super.key, required this.tableroId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tablero Kanban')),
      body: const Center(
        child: Text('Vista Kanban del tablero (pendiente de implementar detalles)'),
      ),
    );
  }
}
