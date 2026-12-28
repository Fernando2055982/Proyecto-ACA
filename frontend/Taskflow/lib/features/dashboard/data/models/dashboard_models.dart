import 'package:taskflow_front/core/models/entidades.dart';

class TableroModel {
  final String id;
  final String nombre;
  final String descripcion;
  final String empresaId;
  final String propietarioId;
  final DateTime creadoEn;
  final DateTime actualizadoEn;

  const TableroModel({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.empresaId,
    required this.propietarioId,
    required this.creadoEn,
    required this.actualizadoEn,
  });

  factory TableroModel.fromJson(Map<String, dynamic> json) => TableroModel(
        id: json['id'] as String,
        nombre: json['nombre'] as String,
        descripcion: json['descripcion'] as String? ?? '',
        empresaId: json['empresa_id'] as String? ?? '',
        propietarioId: json['propietario_id'] as String? ?? '',
        creadoEn: DateTime.parse(json['creado_en'] as String? ?? DateTime.now().toIso8601String()),
        actualizadoEn: DateTime.parse(json['actualizado_en'] as String? ?? DateTime.now().toIso8601String()),
      );

  TableroEntity toEntity() => TableroEntity(
        id: id,
        nombre: nombre,
        descripcion: descripcion,
        empresaId: empresaId,
        propietarioId: propietarioId,
        creadoEn: creadoEn,
        actualizadoEn: actualizadoEn,
      );
}

class EstadoModel {
  final String id;
  final String nombre;
  final String tipo;
  final String tableroId;
  final int orden;
  final String? color;

  const EstadoModel({
    required this.id,
    required this.nombre,
    required this.tipo,
    required this.tableroId,
    required this.orden,
    this.color,
  });

  factory EstadoModel.fromJson(Map<String, dynamic> json) => EstadoModel(
        id: json['id'] as String,
        nombre: json['nombre'] as String,
        tipo: json['tipo'] as String,
        tableroId: json['tablero_id'] as String,
        orden: json['orden'] as int? ?? 0,
        color: json['color'] as String?,
      );

  EstadoEntity toEntity() => EstadoEntity(
        id: id,
        nombre: nombre,
        tipo: tipo,
        tableroId: tableroId,
        orden: orden,
        color: color,
      );
}

class TareaModel {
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

  const TareaModel({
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

  factory TareaModel.fromJson(Map<String, dynamic> json) => TareaModel(
        id: json['id'] as String,
        tableroId: json['tablero_id'] as String,
        estadoId: json['estado_id'] as String,
        sprintId: json['sprint_id'] as String?,
        padreId: json['padre_id'] as String?,
        titulo: json['titulo'] as String,
        descripcion: json['descripcion'] as String?,
        prioridad: json['prioridad'] as int? ?? 1,
        fechaInicio: json['fecha_inicio'] != null
            ? DateTime.parse(json['fecha_inicio'])
            : null,
        fechaLimite: json['fecha_limite'] != null
            ? DateTime.parse(json['fecha_limite'])
            : null,
        suspendida: json['suspendida'] as bool? ?? false,
        minutosSuspendidaTotal: json['minutos_suspendida_total'] as int? ?? 0,
        camposPersonalizados:
            (json['campos_personalizados'] as Map<String, dynamic>? ?? {}),
        creadoEn: DateTime.parse(json['creado_en'] as String? ??
            DateTime.now().toIso8601String()),
        actualizadoEn: DateTime.parse(json['actualizado_en'] as String? ??
            DateTime.now().toIso8601String()),
      );

  TareaEntity toEntity() => TareaEntity(
        id: id,
        tableroId: tableroId,
        estadoId: estadoId,
        sprintId: sprintId,
        padreId: padreId,
        titulo: titulo,
        descripcion: descripcion,
        prioridad: prioridad,
        fechaInicio: fechaInicio,
        fechaLimite: fechaLimite,
        suspendida: suspendida,
        minutosSuspendidaTotal: minutosSuspendidaTotal,
        camposPersonalizados: camposPersonalizados,
        creadoEn: creadoEn,
        actualizadoEn: actualizadoEn,
      );
}
