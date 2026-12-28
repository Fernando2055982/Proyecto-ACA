import 'package:flutter/foundation.dart';

class TareaProvider extends ChangeNotifier {
  bool _cargando = false;
  String? _error;

  TareaProvider();

  bool get cargando => _cargando;
  String? get error => _error;

  void _setCargando(bool v) { _cargando = v; notifyListeners(); }
  void _setError(String? e) { _error = e; notifyListeners(); }
}
