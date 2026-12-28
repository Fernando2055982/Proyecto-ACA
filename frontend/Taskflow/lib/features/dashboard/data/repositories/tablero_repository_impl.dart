import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/core/models/respuesta.dart';
import 'package:taskflow_front/features/dashboard/data/datasources/tablero_remote_datasource.dart';
import 'package:taskflow_front/features/dashboard/data/models/dashboard_models.dart';
import 'package:taskflow_front/features/dashboard/domain/repositories/tablero_repository.dart';

class TableroRepositoryImpl implements TableroRepository {
  final TableroRemoteDataSource remote;
  final FlutterSecureStorage storage;

  TableroRepositoryImpl({required this.remote, required this.storage});

  Future<String?> _token() => storage.read(key: 'auth_token');

  @override
  Future<ApiResponse<List<TableroEntity>>> listar() async {
    final token = await _token();
    if (token == null) return ApiResponse.error('Sin token');
    try {
      final list = await remote.listar();
      return ApiResponse.ok(list.map((e) => e.toEntity()).toList());
    } on AppException catch (e) {
      return ApiResponse.error(e.message);
    } catch (e) {
      return ApiResponse.error(e.toString());
    }
  }

  @override
  Future<ApiResponse<TableroEntity>> obtener(String id) async {
    final token = await _token();
    if (token == null) return ApiResponse.error('Sin token');
    try {
      final t = await remote.obtener(id);
      return ApiResponse.ok(t.toEntity());
    } on AppException catch (e) {
      return ApiResponse.error(e.message);
    } catch (e) {
      return ApiResponse.error(e.toString());
    }
  }

  @override
  Future<ApiResponse<List<EstadoEntity>>> estados(String tableroId) async {
    final token = await _token();
    if (token == null) return ApiResponse.error('Sin token');
    try {
      final list = await remote.estados(tableroId);
      return ApiResponse.ok(list.map((e) => e.toEntity()).toList());
    } on AppException catch (e) {
      return ApiResponse.error(e.message);
    } catch (e) {
      return ApiResponse.error(e.toString());
    }
  }

  @override
  Future<ApiResponse<List<TareaEntity>>> tareas(String tableroId) async {
    final token = await _token();
    if (token == null) return ApiResponse.error('Sin token');
    try {
      final list = await remote.tareas(tableroId);
      return ApiResponse.ok(list.map((e) => e.toEntity()).toList());
    } on AppException catch (e) {
      return ApiResponse.error(e.message);
    } catch (e) {
      return ApiResponse.error(e.toString());
    }
  }
}
