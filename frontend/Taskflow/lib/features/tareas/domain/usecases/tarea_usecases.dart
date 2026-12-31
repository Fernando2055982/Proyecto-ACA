import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/features/dashboard/data/models/dashboard_models.dart';
import 'package:taskflow_front/features/tareas/domain/repositories/tarea_repository.dart';

class ListarTareasUseCase {
  final TareaRepository repository;
  ListarTareasUseCase(this.repository);
  Future<List<TareaCompletaEntity>> call(String tableroId) => repository.listarTareas(tableroId);
}

class CrearTareaUseCase {
  final TareaRepository repository;
  CrearTareaUseCase(this.repository);
  Future<TareaCompletaEntity> call({
    required String tableroId,
    required String titulo,
    String? descripcion,
    String? prioridad,
    DateTime? fechaInicio,
    DateTime? fechaLimite,
  }) async {
    return await repository.crearTarea(
      tableroId: tableroId,
      titulo: titulo,
      descripcion: descripcion,
      prioridad: prioridad,
      fechaInicio: fechaInicio,
      fechaLimite: fechaLimite,
    );
  }
}

class ActualizarTareaUseCase {
  final TareaRepository repository;
  ActualizarTareaUseCase(this.repository);
  Future<TareaCompletaEntity> call({
    required String tareaId,
    String? titulo,
    String? descripcion,
    String? prioridad,
    DateTime? fechaInicio,
    DateTime? fechaLimite,
  }) async {
    return await repository.actualizarTarea(
      tareaId: tareaId,
      titulo: titulo,
      descripcion: descripcion,
      prioridad: prioridad,
      fechaInicio: fechaInicio,
      fechaLimite: fechaLimite,
    );
  }
}

class CambiarEstadoTareaUseCase {
  final TareaRepository repository;
  CambiarEstadoTareaUseCase(this.repository);
  Future<void> call(String tareaId, String estadoId) =>
      repository.cambiarEstado(tareaId, estadoId);
}

class AsignarTareaUseCase {
  final TareaRepository repository;
  AsignarTareaUseCase(this.repository);
  Future<void> call(String tareaId, String usuarioId) =>
      repository.asignarTarea(tareaId, usuarioId);
}

class ComentarTareaUseCase {
  final TareaRepository repository;
  ComentarTareaUseCase(this.repository);
  Future<void> call(String tareaId, String texto) =>
      repository.comentarTarea(tareaId, texto);
}

class ObtenerHistorialTareaUseCase {
  final TareaRepository repository;
  ObtenerHistorialTareaUseCase(this.repository);
  Future<List<Map<String, dynamic>>> call(String tareaId) =>
      repository.obtenerHistorial(tareaId);
}

class ArchivarTareaUseCase {
  final TareaRepository repository;
  ArchivarTareaUseCase(this.repository);
  Future<void> call(String tareaId) => repository.archivarTarea(tareaId);
}
