import 'package:flutter/foundation.dart';

class NotificacionesProvider extends ChangeNotifier {
  bool _cargando = false;
  String? _error;

  NotificacionesProvider();

  bool get cargando => _cargando;
  String? get error => _error;

  void _setCargando(bool v) { _cargando = v; notifyListeners(); }
  void _setError(String? e) { _error = e; notifyListeners(); }
}
