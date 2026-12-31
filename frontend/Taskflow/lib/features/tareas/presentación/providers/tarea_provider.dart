import 'package:flutter/foundation.dart';
import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/features/dashboard/data/models/dashboard_models.dart';
import 'package:taskflow_front/features/tareas/domain/usecases/tarea_usecases.dart';

class TareaProvider extends ChangeNotifier {
  final ListarTareasUseCase listarTareas;
  final CrearTareaUseCase crearTarea;
  final CambiarEstadoTareaUseCase cambiarEstado;
  final AsignarTareaUseCase asignarTarea;
  final ComentarTareaUseCase comentarTarea;
  final ArchivarTareaUseCase archivarTarea;

  bool _cargando = false;
  String? _error;
  List<TareaCompletaEntity> _tareas = [];

  TareaProvider({
    required this.listarTareas,
    required this.crearTarea,
    required this.cambiarEstado,
    required this.asignarTarea,
    required this.comentarTarea,
    required this.archivarTarea,
  });

  bool get cargando => _cargando;
  String? get error => _error;
  List<TareaCompletaEntity> get tareas => _tareas;

  void _setCargando(bool v) { _cargando = v; notifyListeners(); }
  void _setError(String? e) { _error = e; notifyListeners(); }

  Future<void> cargarTareas(String tableroId) async {
    _setCargando(true);
    _setError(null);
    try {
      _tareas = await listarTareas(tableroId);
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setCargando(false);
    }
  }

  void limpiarError() { _error = null; notifyListeners(); }
}
