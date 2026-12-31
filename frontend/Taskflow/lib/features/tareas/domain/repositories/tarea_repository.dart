import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/features/dashboard/data/models/dashboard_models.dart';

abstract class TareaRepository {
  Future<List<TareaCompletaEntity>> listarTareas(String tableroId);
  Future<TareaCompletaEntity> crearTarea({
    required String tableroId,
    required String titulo,
    String? descripcion,
    String? prioridad,
    DateTime? fechaInicio,
    DateTime? fechaLimite,
  });
  Future<TareaCompletaEntity> actualizarTarea({
    required String tareaId,
    String? titulo,
    String? descripcion,
    String? prioridad,
    DateTime? fechaInicio,
    DateTime? fechaLimite,
  });
  Future<void> cambiarEstado(String tareaId, String estadoId);
  Future<void> asignarTarea(String tareaId, String usuarioId);
  Future<void> comentarTarea(String tareaId, String texto);
  Future<List<Map<String, dynamic>>> obtenerHistorial(String tareaId);
  Future<void> archivarTarea(String tareaId);
}
