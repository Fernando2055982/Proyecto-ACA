import 'package:taskflow_front/core/api/taskflow_api.dart';
import 'package:taskflow_front/core/models/respuesta.dart';
import 'package:taskflow_front/features/dashboard/data/models/dashboard_models.dart';

class TableroRemoteDataSource {
  TableroRemoteDataSource(this.api);

  final TaskFlowApi api;

  Future<List<TableroModel>> listar() async =>
      (await api.list('/tableros')).map(TableroModel.fromJson).toList();

  Future<Json> _tablero(String id) async {
    final boards = await api.list('/tableros');
    for (final board in boards) {
      if (board['id'] == id) return board;
    }
    throw AppException('Tablero no encontrado.', 404);
  }

  Future<TableroModel> obtener(String id) async =>
      TableroModel.fromJson(await _tablero(id));

  Future<List<EstadoModel>> estados(String tableroId) async {
    final board = await _tablero(tableroId);
    return (board['estados'] as List)
        .cast<Json>()
        .map(EstadoModel.fromJson)
        .toList();
  }

  Future<List<TareaModel>> tareas(String tableroId) async =>
      (await api.list(
        '/tareas',
        query: {'tablero_id': tableroId, 'por_pagina': '100'},
      )).map(TareaModel.fromJson).toList();
}
