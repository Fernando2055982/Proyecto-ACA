import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/features/dashboard/data/models/dashboard_models.dart';
import 'package:taskflow_front/features/tareas/data/datasources/tarea_remote_datasource.dart';
import 'package:taskflow_front/features/tareas/domain/repositories/tarea_repository.dart';

class TareaRepositoryImpl implements TareaRepository {
  final TareaRemoteDataSource remote;

  TareaRepositoryImpl({required this.remote});

  Future<List<TareaCompletaEntity>> listarTareas(String tableroId) async {
    final list = await remote.tareas(tableroId);
    return list.map((e) => e.toEntityCompleto()).toList();
  }

  Future<TareaCompletaEntity> crearTarea({
    required String tableroId,
    required String titulo,
    String? descripcion,
    String? prioridad,
    DateTime? fechaInicio,
    DateTime? fechaLimite,
  }) async {
    final model = await remote.crearTarea(
      tableroId: tableroId,
      titulo: titulo,
      descripcion: descripcion,
      prioridad: prioridad,
      fechaInicio: fechaInicio,
      fechaLimite: fechaLimite,
    );
    return model.toEntityCompleto();
  }

  Future<TareaCompletaEntity> actualizarTarea({
    required String tareaId,
    String? titulo,
    String? descripcion,
    String? prioridad,
    DateTime? fechaInicio,
    DateTime? fechaLimite,
  }) async {
    final model = await remote.actualizarTarea(
      tareaId: tareaId,
      titulo: titulo,
      descripcion: descripcion,
      prioridad: prioridad,
      fechaInicio: fechaInicio,
      fechaLimite: fechaLimite,
    );
    return model.toEntityCompleto();
  }

  Future<void> cambiarEstado(String tareaId, String estadoId) async {
    await remote.cambiarEstado(tareaId, estadoId);
  }

  Future<void> asignarTarea(String tareaId, String usuarioId) async {
    await remote.asignarTarea(tareaId, usuarioId);
  }

  Future<void> comentarTarea(String tareaId, String texto) async {
    await remote.comentarTarea(tareaId, texto);
  }

  Future<List<Map<String, dynamic>>> obtenerHistorial(String tareaId) async {
    return await remote.obtenerHistorial(tareaId);
  }

  Future<void> archivarTarea(String tareaId) async {
    await remote.archivarTarea(tareaId);
  }
}
