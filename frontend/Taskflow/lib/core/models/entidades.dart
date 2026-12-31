class UsuarioEntity {
  final String id;
  final String email;
  final String nombre;
  final String rol;
  final bool activo;
  final List<({String id, String nombre, String rol})> empresas;

  const UsuarioEntity({
    required this.id,
    required this.email,
    required this.nombre,
    required this.rol,
    required this.activo,
    this.empresas = const [],
  });
}

class TableroEntity {
  final String id;
  final String nombre;
  final String descripcion;
  final String empresaId;
  final String propietarioId;
  final DateTime creadoEn;
  final DateTime actualizadoEn;

  const TableroEntity({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.empresaId,
    required this.propietarioId,
    required this.creadoEn,
    required this.actualizadoEn,
  });
}

class EstadoEntity {
  final String id;
  final String nombre;
  final String tipo;
  final String tableroId;
  final int orden;
  final String? color;

  const EstadoEntity({
    required this.id,
    required this.nombre,
    required this.tipo,
    required this.tableroId,
    required this.orden,
    this.color,
  });
}

class TareaEntity {
  final String id;
  final String tableroId;
  final String estadoId;
  final String? sprintId;
  final String? padreId;
  final String titulo;
  final String? descripcion;
  final int prioridad;
  final DateTime? fechaInicio;
  final DateTime? fechaLimite;
  final bool suspendida;
  final int minutosSuspendidaTotal;
  final Map<String, dynamic> camposPersonalizados;
  final DateTime creadoEn;
  final DateTime actualizadoEn;

  const TareaEntity({
    required this.id,
    required this.tableroId,
    required this.estadoId,
    this.sprintId,
    this.padreId,
    required this.titulo,
    this.descripcion,
    required this.prioridad,
    this.fechaInicio,
    this.fechaLimite,
    required this.suspendida,
    required this.minutosSuspendidaTotal,
    required this.camposPersonalizados,
    required this.creadoEn,
    required this.actualizadoEn,
  });
}

class MiembroTableroEntity {
  final String id;
  final String tableroId;
  final String usuarioId;
  final String rol;

  const MiembroTableroEntity({
    required this.id,
    required this.tableroId,
    required this.usuarioId,
    required this.rol,
  });
}

class EmpresaEntity {
  final String id;
  final String nombre;
  final String nombreNormalizado;
  final String? usuarioCreadorId;
  final DateTime creadoEn;

  const EmpresaEntity({
    required this.id,
    required this.nombre,
    required this.nombreNormalizado,
    this.usuarioCreadorId,
    required this.creadoEn,
  });
}

class NotificacionEntity {
  final String id;
  final String usuarioId;
  final String tipo;
  final String? tableroId;
  final String? tareaId;
  final String mensaje;
  final bool leida;
  final DateTime creadoEn;

  const NotificacionEntity({
    required this.id,
    required this.usuarioId,
    required this.tipo,
    this.tableroId,
    this.tareaId,
    required this.mensaje,
    required this.leida,
    required this.creadoEn,
  });
}

class ComentarioEntity {
  final String id;
  final String tareaId;
  final String usuarioId;
  final String contenido;
  final DateTime creadoEn;

  const ComentarioEntity({
    required this.id,
    required this.tareaId,
    required this.usuarioId,
    required this.contenido,
    required this.creadoEn,
  });
}
