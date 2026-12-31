class Roles {
  Roles._();

  static const String superAdmin = 'super_admin';
  static const String admin = 'ADMIN_EMPRESA';
  static const String colaborador = 'COLABORADOR';

  static bool esSuperAdmin(String rol) => rol == superAdmin || rol == 'SUPERADMIN';
  static bool esAdmin(String rol) => rol == admin || rol == 'admin';
  static bool esColaborador(String rol) => rol == colaborador || rol == 'colaborador';

  static bool puedeCrearEmpresa(String rol) => esSuperAdmin(rol);
  static bool puedeCrearTablero(String rol) => esAdmin(rol);
  static bool puedeAsignarTareas(String rol) => esAdmin(rol);
  static bool puedeActualizarProgreso(String rol) => !esSuperAdmin(rol);
}
