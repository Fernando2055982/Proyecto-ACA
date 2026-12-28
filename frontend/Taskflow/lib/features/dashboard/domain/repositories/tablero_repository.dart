import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/core/models/respuesta.dart';

abstract class TableroRepository {
  Future<ApiResponse<List<TableroEntity>>> listar();
  Future<ApiResponse<TableroEntity>> obtener(String id);
  Future<ApiResponse<List<EstadoEntity>>> estados(String tableroId);
  Future<ApiResponse<List<TareaEntity>>> tareas(String tableroId);
}
