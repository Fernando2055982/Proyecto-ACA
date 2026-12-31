import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/core/models/respuesta.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';
import 'package:taskflow_front/features/dashboard/data/datasources/tablero_remote_datasource.dart';
import 'package:taskflow_front/features/dashboard/data/models/dashboard_models.dart';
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

  List<EstadoEntity> _estados = [];
  List<TareaEntity> _tareas = [];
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
      // Get boards to find this tablero's estados
      final boards = await _remote.listar();
      final board = boards.firstWhere((b) => b.id == widget.tableroId, orElse: () => boards.first);
      _tableroNombre = board.nombre;

      // Get tasks for this tablero
      final tareas = await _remote.tareas(widget.tableroId);

      setState(() {
        _estados = board.estados.map((e) => e.toEntity()).toList();
        _tareas = tareas.map((t) => t.toEntity()).toList();
        _cargando = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  List<TareaEntity> _tareasPorEstado(String estadoId) {
    return _tareas.where((t) => t.estadoId == estadoId).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tableroNombre.isNotEmpty ? _tableroNombre : 'Tablero Kanban'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _cargar),
        ],
      ),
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
                        return _KanbanColumn(estado: estado, tareas: tareas);
                      },
                    ),
    );
  }
}

class _KanbanColumn extends StatelessWidget {
  final EstadoEntity estado;
  final List<TareaEntity> tareas;

  const _KanbanColumn({required this.estado, required this.tareas});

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
                return _TareaCard(tarea: t);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TareaCard extends StatelessWidget {
  final TareaEntity tarea;

  const _TareaCard({required this.tarea});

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
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _prioridadColor(tarea.prioridad),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tarea.titulo,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            if (tarea.descripcion != null && tarea.descripcion!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                tarea.descripcion!,
                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            if (tarea.fechaLimite != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.calendar_today, size: 12, color: Color(0xFF64748B)),
                  const SizedBox(width: 4),
                  Text(
                    '${tarea.fechaLimite!.day}/${tarea.fechaLimite!.month}/${tarea.fechaLimite!.year}',
                    style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
