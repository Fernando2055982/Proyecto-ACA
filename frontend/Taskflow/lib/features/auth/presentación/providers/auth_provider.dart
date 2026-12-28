import 'package:flutter/foundation.dart';
import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/features/auth/domain/usecases/auth_usecases.dart';

class AuthProvider extends ChangeNotifier {
  final LoginUseCase loginUseCase;
  final ObtenerSesionUseCase obtenerSesionUseCase;
  final CerrarSesionUseCase cerrarSesionUseCase;

  AuthProvider({
    required LoginUseCase login,
    required ObtenerSesionUseCase obtenerSesion,
    required CerrarSesionUseCase cerrarSesion,
  })  : loginUseCase = login,
        obtenerSesionUseCase = obtenerSesion,
        cerrarSesionUseCase = cerrarSesion;

  bool _cargando = false;
  String? _error;
  UsuarioEntity? _usuario;

  bool get cargando => _cargando;
  String? get error => _error;
  UsuarioEntity? get usuario => _usuario;
  bool get isAuthenticated => _usuario != null;

  void _setCargando(bool v) {
    _cargando = v;
    notifyListeners();
  }

  void _setError(String? e) {
    _error = e;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    _setCargando(true);
    _setError(null);
    try {
      final result = await loginUseCase(email, password);
      if (result.ok && result.usuario != null) {
        _usuario = result.usuario;
      } else {
        _setError(result.error ?? 'Credenciales inválidas');
      }
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setCargando(false);
    }
  }

  Future<void> cargarSesion() async {
    _setCargando(true);
    _setError(null);
    try {
      final result = await obtenerSesionUseCase();
      if (result.ok && result.usuario != null) {
        _usuario = result.usuario;
      }
    } catch (_) {
      _usuario = null;
    } finally {
      _setCargando(false);
    }
  }

  Future<void> logout() async {
    _setCargando(true);
    try {
      await cerrarSesionUseCase();
    } catch (_) {}
    _usuario = null;
    _error = null;
    _setCargando(false);
  }

  void limpiarError() {
    _error = null;
    notifyListeners();
  }
}
