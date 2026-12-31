import 'package:flutter/foundation.dart';
import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/features/auth/domain/usecases/auth_usecases.dart';
import 'package:taskflow_front/features/dashboard/data/datasources/tablero_remote_datasource.dart';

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
  List<Map<String, dynamic>> _empresas = [];
  String? _empresaId;

  bool get cargando => _cargando;
  String? get error => _error;
  UsuarioEntity? get usuario => _usuario;
  bool get isAuthenticated => _usuario != null;
  List<Map<String, dynamic>> get empresas => _empresas;
  String? get empresaId => _empresaId;
  bool get isSuperAdmin => _usuario?.rol == 'super_admin';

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
        _empresas = result.empresas;
        if (result.empresas.isNotEmpty) {
          _empresaId = result.empresas.first['id'] as String?;
          EmpresaContext.empresaId = _empresaId;
        }
      } else {
        _setError(result.error ?? 'Credenciales inválidas');
      }
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setCargando(false);
    }
  }

  Future<void> _cargarEmpresas() async {
    // The login response doesn't include empresas in UsuarioEntity
    // We'll store them when available from the me() endpoint
    // For now, set empresaId to null and let the dashboard handle it
    notifyListeners();
  }

  Future<void> cargarSesion() async {
    _setCargando(true);
    _setError(null);
    try {
      final result = await obtenerSesionUseCase();
      if (result.ok && result.usuario != null) {
        _usuario = result.usuario;
        _empresas = result.empresas;
        if (result.empresas.isNotEmpty && _empresaId == null) {
          _empresaId = result.empresas.first['id'] as String?;
          EmpresaContext.empresaId = _empresaId;
        }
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
    _empresas = [];
    _empresaId = null;
    EmpresaContext.empresaId = null;
    _setCargando(false);
  }

  void setEmpresas(List<Map<String, dynamic>> empresas) {
    _empresas = empresas;
    if (empresas.isNotEmpty && _empresaId == null) {
      _empresaId = empresas.first['id'] as String?;
      EmpresaContext.empresaId = _empresaId;
    }
    notifyListeners();
  }

  void setEmpresaId(String? id) {
    _empresaId = id;
    EmpresaContext.empresaId = id;
    notifyListeners();
  }

  void limpiarError() {
    _error = null;
    notifyListeners();
  }
}
