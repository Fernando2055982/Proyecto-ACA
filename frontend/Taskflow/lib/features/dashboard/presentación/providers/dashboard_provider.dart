import 'package:flutter/foundation.dart';
import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/core/models/respuesta.dart';
import 'package:taskflow_front/features/dashboard/domain/usecases/tablero_usecases.dart';

class DashboardProvider extends ChangeNotifier {
  final ListarTablerosUseCase listarTableros;
  bool _cargando = false;
  String? _error;
  List<TableroEntity> _tableros = [];

  DashboardProvider({required this.listarTableros});

  bool get cargando => _cargando;
  String? get error => _error;
  List<TableroEntity> get tableros => _tableros;

  void _setCargando(bool v) { _cargando = v; notifyListeners(); }
  void _setError(String? e) { _error = e; notifyListeners(); }

  Future<void> cargar() async {
    _setCargando(true);
    _setError(null);
    try {
      final result = await listarTableros();
      if (result.ok) _tableros = result.data ?? [];
      else _setError(result.error ?? 'Error al cargar tableros');
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setCargando(false);
    }
  }

  void limpiarError() { _error = null; notifyListeners(); }
}
