import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:taskflow_front/core/config/app_config.dart';
import 'package:taskflow_front/core/cons/roles.dart';
import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';
import 'package:taskflow_front/features/dashboard/data/datasources/tablero_remote_datasource.dart';
import 'package:taskflow_front/features/dashboard/data/models/dashboard_models.dart';
import 'package:taskflow_front/features/tareas/data/datasources/tarea_remote_datasource.dart';

class TareaDetallePage extends StatefulWidget {
  final String tableroId;
  final TareaCompletaEntity tarea;

  const TareaDetallePage({
    super.key,
    required this.tableroId,
    required this.tarea,
  });

  @override
  State<TareaDetallePage> createState() => _TareaDetallePageState();
}

class _TareaDetallePageState extends State<TareaDetallePage> {
  final _remote = TareaRemoteDataSource(
    client: http.Client(),
    storage: const FlutterSecureStorage(),
  );
  final _tableroRemote = TableroRemoteDataSource(
    client: http.Client(),
    storage: const FlutterSecureStorage(),
  );

  bool _cargando = false;
  String? _error;
  List<Map<String, dynamic>> _estados = [];
  List<Map<String, dynamic>> _usuarios = [];
  List<String> _responsables = [];
  List<Map<String, dynamic>> _comentarios = [];
  String? _estadoSeleccionado;
  String? _usuarioSeleccionado;
  final _comentarioCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _estadoSeleccionado = widget.tarea.estadoId;
    _cargarEstados();
    _cargarUsuarios();
    _cargarDetalle();
  }

  Future<void> _cargarDetalle() async {
    try {
      final data = await _remote.detalleTarea(widget.tarea.id);
      final responsables = (data['responsables'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList();
      final comentariosRaw = data['comentarios'];
      List<Map<String, dynamic>> comentarios = [];
      if (comentariosRaw is Map<String, dynamic>) {
        comentarios = (comentariosRaw['data'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>();
      } else if (comentariosRaw is List<dynamic>) {
        comentarios = comentariosRaw.cast<Map<String, dynamic>>();
      }
      if (!mounted) return;
      setState(() {
        _responsables = responsables;
        _comentarios = comentarios;
        _usuarioSeleccionado = responsables.isNotEmpty ? responsables.first : null;
      });
    } catch (_) {}
  }

  Future<void> _cargarEstados() async {
    try {
      final boards = await _tableroRemote.listar();
      final board = boards.firstWhere((b) => b.id == widget.tableroId);
      setState(() {
        _estados = board.estados.map((e) => <String, dynamic>{
          'id': e.id,
          'nombre': e.nombre,
          'tipo': e.tipo,
        }).toList();
      });
    } catch (_) {}
  }

  Future<void> _cargarUsuarios() async {
    try {
      final token = await const FlutterSecureStorage().read(key: 'auth_token');
      final headers = <String, String>{
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
        if (EmpresaContext.empresaId != null) 'X-Empresa-Id': EmpresaContext.empresaId!,
      };
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/usuarios'),
        headers: headers,
      ).timeout(AppConfig.requestTimeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final data = body['data'] as Map<String, dynamic>;
        final items = data['data'] as List<dynamic>? ?? [];
        setState(() {
          _usuarios = items.cast<Map<String, dynamic>>();
        });
      }
    } catch (_) {}
  }

  Color _prioridadColor(int p) {
    switch (p) {
      case 4:
        return const Color(0xFFDC2626);
      case 3:
        return const Color(0xFFEF4444);
      case 2:
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFF10B981);
    }
  }

  Future<void> _cambiarEstado(String nuevoEstadoId) async {
    setState(() { _cargando = true; _error = null; });
    try {
      await _remote.cambiarEstado(widget.tarea.id, nuevoEstadoId);
      setState(() { _estadoSeleccionado = nuevoEstadoId; _cargando = false; });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() { _error = e.toString(); _cargando = false; });
    }
  }

  Future<void> _asignarUsuario(String? usuarioId) async {
    if (usuarioId == null) return;
    setState(() { _cargando = true; _error = null; });
    try {
      await _remote.asignarTarea(widget.tarea.id, usuarioId);
      await _cargarDetalle();
      if (!mounted) return;
      setState(() { _usuarioSeleccionado = usuarioId; _cargando = false; });
    } catch (e) {
      setState(() { _error = e.toString(); _cargando = false; });
    }
  }

  Future<void> _agregarComentario() async {
    if (_comentarioCtrl.text.trim().isEmpty) return;
    setState(() { _cargando = true; _error = null; });
    try {
      await _remote.comentarTarea(widget.tarea.id, _comentarioCtrl.text.trim());
      _comentarioCtrl.clear();
      await _cargarDetalle();
      if (!mounted) return;
      setState(() { _cargando = false; });
    } catch (e) {
      setState(() { _error = e.toString(); _cargando = false; });
    }
  }

  Future<void> _archivarTarea() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Archivar tarea'),
        content: const Text('¿Estás seguro de archivar esta tarea?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Archivar')),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() { _cargando = true; _error = null; });
    try {
      await _remote.archivarTarea(widget.tarea.id);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() { _error = e.toString(); _cargando = false; });
    }
  }

  Future<void> _editarTarea() async {
    final nombreCtrl = TextEditingController(text: widget.tarea.titulo);
    final descCtrl = TextEditingController(text: widget.tarea.descripcion ?? '');
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar tarea'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nombreCtrl, decoration: const InputDecoration(labelText: 'Título')),
              const SizedBox(height: 12),
              TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Descripción'), maxLines: 3),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar')),
        ],
      ),
    );
    if (result != true) return;
    setState(() { _cargando = true; _error = null; });
    try {
      await _remote.actualizarTarea(
        tareaId: widget.tarea.id,
        titulo: nombreCtrl.text.trim(),
        descripcion: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() { _error = e.toString(); _cargando = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final puedeEditarTitulo = auth.usuario != null && Roles.esAdmin(auth.usuario!.rol);
    final puedeCambiarEstado = auth.usuario != null && !Roles.esSuperAdmin(auth.usuario!.rol);
    final puedeComentar = auth.usuario != null && Roles.esAdmin(auth.usuario!.rol);
    final puedeAsignar = auth.usuario != null && Roles.esAdmin(auth.usuario!.rol);
    final puedeArchivar = auth.usuario != null && Roles.esAdmin(auth.usuario!.rol);
    final estadoActual = _estados.firstWhere((e) => e['id'] == widget.tarea.estadoId, orElse: () => {'nombre': 'Desconocido', 'tipo': ''});

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de tarea'),
        actions: [
          if (puedeEditarTitulo) IconButton(icon: const Icon(Icons.edit), onPressed: _editarTarea),
          if (puedeArchivar) IconButton(icon: const Icon(Icons.delete_outline), onPressed: _archivarTarea),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    color: const Color(0xFF1E293B),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(color: _prioridadColor(widget.tarea.prioridad), shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  widget.tarea.titulo,
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Estado: ${estadoActual['nombre'] ?? ''}',
                            style: const TextStyle(color: Color(0xFF94A3B8)),
                          ),
                          const SizedBox(height: 8),
                          if (widget.tarea.descripcion != null && widget.tarea.descripcion!.isNotEmpty) ...[
                            Text(widget.tarea.descripcion!, style: const TextStyle(color: Colors.white70)),
                            const SizedBox(height: 12),
                          ],
                          Row(
                            children: [
                              Icon(Icons.access_time, size: 16, color: const Color(0xFF94A3B8)),
                              const SizedBox(width: 8),
                              Text('Creada: ${widget.tarea.creadoEn.day}/${widget.tarea.creadoEn.month}/${widget.tarea.creadoEn.year}', style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                            ],
                          ),
                          if (widget.tarea.fechaLimite != null) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(Icons.calendar_today, size: 16, color: const Color(0xFF94A3B8)),
                                const SizedBox(width: 8),
                                Text('Límite: ${widget.tarea.fechaLimite!.day}/${widget.tarea.fechaLimite!.month}/${widget.tarea.fechaLimite!.year}', style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Cambiar estado
                  if (puedeCambiarEstado && _estados.isNotEmpty) ...[
                    const Text('Cambiar estado', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 8),
                    DropdownButton<String>(
                      value: _estadoSeleccionado,
                      isExpanded: true,
                      items: _estados.map((e) {
                        return DropdownMenuItem<String>(
                          value: e['id'] as String,
                          child: Text(e['nombre'] as String? ?? ''),
                        );
                      }).toList(),
                      onChanged: (id) {
                        if (id != null) _cambiarEstado(id);
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                  // Asignar usuario
                  if (puedeAsignar && _usuarios.isNotEmpty) ...[
                    const Text('Asignar a', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 8),
                    DropdownButton<String?>(
                      value: _usuarioSeleccionado,
                      isExpanded: true,
                      hint: const Text('Seleccionar responsable'),
                      items: [
                        const DropdownMenuItem<String?>(value: null, child: Text('Ninguno')),
                        ..._usuarios.map((u) {
                          return DropdownMenuItem<String?>(
                            value: u['id'] as String?,
                            child: Text('${u['nombre'] ?? ''} (${u['email'] ?? ''})'),
                          );
                        }),
                      ],
                      onChanged: _asignarUsuario,
                    ),
                    const SizedBox(height: 16),
                  ],
                  // Responsables actuales
                  if (_responsables.isNotEmpty) ...[
                    const Text('Responsable(s)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _responsables.map((uid) {
                        final u = _usuarios.firstWhere(
                          (x) => x['id'] == uid,
                          orElse: () => <String, dynamic>{'nombre': uid, 'email': ''},
                        );

                        return Chip(
                          label: Text('${u['nombre'] ?? uid} (${u['email'] ?? ''})'),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                  ],
                  // Agregar comentario
                  if (puedeComentar) ...[
                    const Text('Agregar comentario', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _comentarioCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Escribe un comentario',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: _agregarComentario,
                      icon: const Icon(Icons.send),
                      label: const Text('Enviar'),
                    ),
                    const SizedBox(height: 16),
                  ],
                  // Comentarios
                  const Text('Comentarios', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 8),
                  if (_comentarios.isEmpty)
                    const Text('Sin comentarios', style: TextStyle(color: Color(0xFF94A3B8)))
                  else
                    ..._comentarios.map((c) {
                      return Card(
                        color: const Color(0xFF0F172A),
                        margin: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          title: Text(
                            c['texto'] ?? '',
                            style: const TextStyle(color: Colors.white, fontSize: 13),
                          ),
                          subtitle: Text(
                            c['creado_en']?.toString() ?? '',
                            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10),
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 16),
                  // Historial
                  const Text('Historial', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 8),
                  FutureBuilder<List<Map<String, dynamic>>>(
                    future: _remote.obtenerHistorial(widget.tarea.id),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError || snapshot.data == null || snapshot.data!.isEmpty) {
                        return const Text('Sin historial', style: TextStyle(color: Color(0xFF94A3B8)));
                      }
                      final historial = snapshot.data!;
                      return Column(
                        children: historial.take(10).map((h) {
                          return Card(
                            color: const Color(0xFF0F172A),
                            margin: const EdgeInsets.only(bottom: 6),
                            child: ListTile(
                              title: Text(h['evento'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 12)),
                              subtitle: Text('${h['usuario_nombre'] ?? 'Usuario'} · ${h['ocurrido_en'] ?? ''}', style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(_error!, style: const TextStyle(color: Color(0xFFEF4444))),
                    ),
                ],
              ),
            ),
    );
  }
}
