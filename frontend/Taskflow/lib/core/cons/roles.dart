class Roles {
  Roles._();

  static const String superAdmin = 'super_admin';
  static const String admin = 'admin';
  static const String colaborador = 'colaborador';

  static bool esSuperAdmin(String rol) => rol == superAdmin;
  static bool esAdmin(String rol) => rol == admin || rol == superAdmin;
  static bool esColaborador(String rol) => rol == colaborador;

  static bool puedeCrearEmpresa(String rol) => rol == superAdmin;
  static bool puedeCrearTablero(String rol) => rol == admin || rol == superAdmin;
  static bool puedeAsignarTareas(String rol) => rol == admin || rol == superAdmin;
  static bool puedeActualizarProgreso(String rol) => true;
}
