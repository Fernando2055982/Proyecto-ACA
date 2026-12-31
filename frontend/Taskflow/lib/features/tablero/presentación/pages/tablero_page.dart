import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:taskflow_front/core/config/app_config.dart';
import 'package:taskflow_front/core/cons/roles.dart';
import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';
import 'package:taskflow_front/features/dashboard/data/datasources/tablero_remote_datasource.dart';
import 'package:taskflow_front/features/dashboard/data/models/dashboard_models.dart';
import 'package:taskflow_front/features/tareas/data/datasources/tarea_remote_datasource.dart';
import 'package:taskflow_front/features/tareas/presentación/pages/tarea_detalle_page.dart';
import 'package:provider/provider.dart';

class TableroPage extends StatefulWidget {
  final String tableroId;

  const TableroPage({super.key, required this.tableroId});

  @override
  State<TableroPage> createState() => _TableroPageState();
}

class _TableroPageState extends State<TableroPage> {
  final _remote = TableroRemoteDataSource(
    client: http.Client(),
    storage: const FlutterSecureStorage(),
  );
  final _tareaRemote = TareaRemoteDataSource(
    client: http.Client(),
    storage: const FlutterSecureStorage(),
  );

  List<EstadoEntity> _estados = [];
  List<TareaCompletaEntity> _tareas = [];
  String _tableroNombre = '';
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final boards = await _remote.listar();
      final board = boards.firstWhere((b) => b.id == widget.tableroId, orElse: () => boards.first);
      _tableroNombre = board.nombre;

      final modelos = await _remote.tareas(widget.tableroId);
      setState(() {
        _estados = board.estados.map((e) => e.toEntity()).toList();
        _tareas = modelos.map((m) => m.toEntityCompleto()).toList();
        _cargando = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  List<TareaCompletaEntity> _tareasPorEstado(String estadoId) {
    return _tareas.where((t) => t.estadoId == estadoId).toList();
  }

  Future<void> _crearTarea() async {
    final tituloCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String prioridadSeleccionada = 'MEDIUM';

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Nueva tarea'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: tituloCtrl,
                  decoration: const InputDecoration(labelText: 'Título'),
                  autofocus: true,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Descripción'),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: prioridadSeleccionada,
                  decoration: const InputDecoration(labelText: 'Prioridad'),
                  items: const [
                    DropdownMenuItem(value: 'LOW', child: Text('Baja')),
                    DropdownMenuItem(value: 'MEDIUM', child: Text('Media')),
                    DropdownMenuItem(value: 'HIGH', child: Text('Alta')),
                    DropdownMenuItem(value: 'URGENT', child: Text('Urgente')),
                  ],
                  onChanged: (v) => setState(() => prioridadSeleccionada = v!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Crear')),
          ],
        ),
      ),
    );

    if (result != true) return;
    if (tituloCtrl.text.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('El título es obligatorio')),
        );
      }
      return;
    }

    setState(() { _cargando = true; _error = null; });
    try {
      await _tareaRemote.crearTarea(
        tableroId: widget.tableroId,
        titulo: tituloCtrl.text.trim(),
        descripcion: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
        prioridad: prioridadSeleccionada,
      );
      _cargar();
    } catch (e) {
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final puedeCrear = auth.usuario != null && (Roles.puedeCrearTablero(auth.usuario!.rol));

    return Scaffold(
      appBar: AppBar(
        title: Text(_tableroNombre.isNotEmpty ? _tableroNombre : 'Tablero Kanban'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _cargar),
          if (puedeCrear) IconButton(icon: const Icon(Icons.add_task), onPressed: _crearTarea),
        ],
      ),
      floatingActionButton: puedeCrear
          ? FloatingActionButton.extended(
              onPressed: _crearTarea,
              label: const Text('Nueva tarea'),
              icon: const Icon(Icons.add),
            )
          : null,
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!, style: const TextStyle(color: Color(0xFFEF4444))),
                      const SizedBox(height: 16),
                      ElevatedButton(onPressed: _cargar, child: const Text('Reintentar')),
                    ],
                  ),
                )
              : _estados.isEmpty
                  ? const Center(child: Text('Sin estados', style: TextStyle(color: Color(0xFF94A3B8))))
                  : ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.all(16),
                      itemCount: _estados.length,
                      itemBuilder: (_, i) {
                        final estado = _estados[i];
                        final tareas = _tareasPorEstado(estado.id);
                        return _KanbanColumn(estado: estado, tareas: tareas, onChanged: _cargar);
                      },
                    ),
    );
  }
}

class _KanbanColumn extends StatelessWidget {
  final EstadoEntity estado;
  final List<TareaCompletaEntity> tareas;
  final VoidCallback onChanged;

  const _KanbanColumn({required this.estado, required this.tareas, required this.onChanged});

  Color _colorForTipo(String tipo) {
    switch (tipo) {
      case 'TODO':
        return const Color(0xFF6B7280);
      case 'DOING':
        return const Color(0xFF6366F1);
      case 'PAUSED':
        return const Color(0xFFF59E0B);
      case 'DONE':
        return const Color(0xFF10B981);
      case 'ARCHIVED':
        return const Color(0xFF4B5563);
      default:
        return const Color(0xFF8B5CF6);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300,
      margin: const EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _colorForTipo(estado.tipo).withValues(alpha: 0.15),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: _colorForTipo(estado.tipo),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    estado.nombre,
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${tareas.length}',
                    style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: tareas.length,
              itemBuilder: (_, i) {
                final t = tareas[i];
                return _TareaCard(tarea: t, onChanged: onChanged);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TareaCard extends StatelessWidget {
  final TareaCompletaEntity tarea;
  final VoidCallback onChanged;

  const _TareaCard({required this.tarea, required this.onChanged});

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

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF0F172A),
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: _prioridadColor(tarea.prioridad), shape: BoxShape.circle),
        ),
        title: Text(
          tarea.titulo,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        subtitle: tarea.descripcion != null && tarea.descripcion!.isNotEmpty
            ? Text(
                tarea.descripcion!,
                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              )
            : null,
        trailing: const Icon(Icons.chevron_right, color: Color(0xFF64748B)),
        onTap: () async {
          final changed = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => TareaDetallePage(tableroId: tarea.tableroId, tarea: tarea),
            ),
          );
          if (changed == true) onChanged();
        },
      ),
    );
  }
}
