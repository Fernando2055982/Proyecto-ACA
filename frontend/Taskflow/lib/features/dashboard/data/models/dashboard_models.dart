import 'dart:convert';
import 'package:taskflow_front/core/models/entidades.dart';

class TableroModel {
  final String id;
  final String nombre;
  final String descripcion;
  final String empresaId;
  final List<EstadoModel> estados;

  const TableroModel({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.empresaId,
    this.estados = const [],
  });

  factory TableroModel.fromJson(Map<String, dynamic> json) {
    final estadosRaw = json['estados'] as List<dynamic>? ?? [];
    return TableroModel(
      id: json['id'] as String,
      nombre: json['nombre'] as String,
      descripcion: json['descripcion'] as String? ?? '',
      empresaId: json['empresa_id'] as String? ?? '',
      estados: estadosRaw.map((e) => EstadoModel.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }

  TableroEntity toEntity() => TableroEntity(
        id: id,
        nombre: nombre,
        descripcion: descripcion,
        empresaId: empresaId,
        propietarioId: '',
        creadoEn: DateTime.now(),
        actualizadoEn: DateTime.now(),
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
  final String titulo;
  final String? descripcion;
  final String prioridad;
  final DateTime? fechaInicio;
  final DateTime? fechaLimite;
  final DateTime creadoEn;
  final DateTime actualizadoEn;

  const TareaModel({
    required this.id,
    required this.tableroId,
    required this.estadoId,
    required this.titulo,
    this.descripcion,
    required this.prioridad,
    this.fechaInicio,
    this.fechaLimite,
    required this.creadoEn,
    required this.actualizadoEn,
  });

  factory TareaModel.fromJson(Map<String, dynamic> json) => TareaModel(
        id: json['id'] as String,
        tableroId: json['tablero_id'] as String,
        estadoId: json['estado_id'] as String,
        titulo: json['titulo'] as String,
        descripcion: json['descripcion'] as String?,
        prioridad: json['prioridad'] as String? ?? 'MEDIUM',
        fechaInicio: json['fecha_inicio'] != null ? DateTime.parse(json['fecha_inicio']) : null,
        fechaLimite: json['fecha_limite'] != null ? DateTime.parse(json['fecha_limite']) : null,
        creadoEn: DateTime.parse(json['creado_en'] as String? ?? DateTime.now().toIso8601String()),
        actualizadoEn: DateTime.parse(json['actualizado_en'] as String? ?? DateTime.now().toIso8601String()),
      );

  TareaEntity toEntity() => TareaEntity(
        id: id,
        tableroId: tableroId,
        estadoId: estadoId,
        titulo: titulo,
        descripcion: descripcion,
        prioridad: _prioridadToInt(prioridad),
        fechaInicio: fechaInicio,
        fechaLimite: fechaLimite,
        suspendida: false,
        minutosSuspendidaTotal: 0,
        camposPersonalizados: {},
        creadoEn: creadoEn,
        actualizadoEn: actualizadoEn,
      );

  TareaCompletaEntity toEntityCompleto() => TareaCompletaEntity(
        id: id,
        tableroId: tableroId,
        estadoId: estadoId,
        titulo: titulo,
        descripcion: descripcion,
        prioridad: _prioridadToInt(prioridad),
        fechaInicio: fechaInicio,
        fechaLimite: fechaLimite,
        suspendida: false,
        minutosSuspendidaTotal: 0,
        camposPersonalizados: {},
        creadoEn: creadoEn,
        actualizadoEn: actualizadoEn,
        responsables: [],
        comentarios: [],
      );
}

class TareaCompletaEntity extends TareaEntity {
  final List<String> responsables;
  final List<Map<String, dynamic>> comentarios;

  TareaCompletaEntity({
    required super.id,
    required super.tableroId,
    required super.estadoId,
    required super.titulo,
    super.descripcion,
    required super.prioridad,
    super.fechaInicio,
    super.fechaLimite,
    required super.suspendida,
    required super.minutosSuspendidaTotal,
    required super.camposPersonalizados,
    required super.creadoEn,
    required super.actualizadoEn,
    this.responsables = const [],
    this.comentarios = const [],
  });
}

int _prioridadToInt(String p) {
  switch (p) {
    case 'LOW':
      return 1;
    case 'MEDIUM':
      return 2;
    case 'HIGH':
      return 3;
    case 'URGENT':
      return 4;
    default:
      return 2;
  }
}
