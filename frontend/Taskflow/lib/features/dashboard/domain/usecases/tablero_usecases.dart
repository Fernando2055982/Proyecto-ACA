import 'package:taskflow_front/core/models/respuesta.dart';
import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/features/dashboard/domain/repositories/tablero_repository.dart';

class ListarTablerosUseCase {
  final TableroRepository repository;
  ListarTablerosUseCase(this.repository);
  Future<ApiResponse<List<TableroEntity>>> call() => repository.listar();
}

class ObtenerTableroUseCase {
  final TableroRepository repository;
  ObtenerTableroUseCase(this.repository);
  Future<ApiResponse<TableroEntity>> call(String id) => repository.obtener(id);
}

class ListarEstadosUseCase {
  final TableroRepository repository;
  ListarEstadosUseCase(this.repository);
  Future<ApiResponse<List<EstadoEntity>>> call(String tableroId) =>
      repository.estados(tableroId);
}

class ListarTareasUseCase {
  final TableroRepository repository;
  ListarTareasUseCase(this.repository);
  Future<ApiResponse<List<TareaEntity>>> call(String tableroId) =>
      repository.tareas(tableroId);
}
