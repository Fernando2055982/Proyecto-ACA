import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:taskflow_front/core/api/taskflow_api.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';

class TableroPage extends StatefulWidget {
  const TableroPage({super.key, required this.tableroId});

  final String tableroId;

  @override
  State<TableroPage> createState() => _TableroPageState();
}

class _TableroPageState extends State<TableroPage> {
  late final TaskFlowApi api = context.read<TaskFlowApi>();
  late Future<({Json board, List<Json> tasks})> data = _load();
  bool saving = false;

  Future<({Json board, List<Json> tasks})> _load() async {
    final results = await Future.wait([
      api.list('/tableros'),
      api.list(
        '/tareas',
        query: {'tablero_id': widget.tableroId, 'por_pagina': '100'},
      ),
    ]);
    return (
      board: results[0].firstWhere((b) => b['id'] == widget.tableroId),
      tasks: results[1],
    );
  }

  void _reload() {
    final refreshedData = _load();
    setState(() {
      data = refreshedData;
    });
  }

  Future<void> _save(String path, String method, [Json? body]) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await api.request(path, method: method, body: body);
      if (mounted) _reload();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<String?> _ask(
    String label, {
    String initial = '',
    int maxLength = 500,
  }) async {
    var value = initial;
    final form = GlobalKey<FormState>();
    return showDialog<String>(
      context: context,
      builder:
          (dialog) => AlertDialog(
            title: Text(label),
            content: Form(
              key: form,
              child: TextFormField(
                initialValue: initial,
                autofocus: true,
                maxLength: maxLength,
                decoration: InputDecoration(labelText: label),
                onChanged: (text) => value = text,
                validator:
                    (text) =>
                        (text ?? '').trim().isEmpty ? 'Escribe un valor' : null,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () {
                  if (form.currentState!.validate())
                    Navigator.pop(dialog, value.trim());
                },
                child: const Text('Guardar'),
              ),
            ],
          ),
    );
  }

  Future<void> _create() async {
    final title = await _ask('Título de la tarea');
    if (title != null && mounted) {
      await _save('/tareas', 'POST', {
        'tablero_id': widget.tableroId,
        'titulo': title,
      });
    }
  }

  static const transitions = {
    'TODO': ['DOING'],
    'DOING': ['TODO', 'CUSTOM'],
    'CUSTOM': ['DOING', 'DONE'],
  };

  Widget _task(Json task, Json current, List<Json> states, bool admin) {
    final allowed = transitions[current['tipo']] ?? [];
    final options = states.where(
      (s) => allowed.contains(s['tipo']) && (admin || s['tipo'] != 'DONE'),
    );
    final path = "/tareas/${task['id']}";
    return Card(
      child: ListTile(
        title: Text(task['titulo'] as String),
        subtitle: Text('Prioridad ${task['prioridad']}'),
        trailing: PopupMenuButton<String>(
          enabled: !saving,
          tooltip: 'Acciones de la tarea',
          onSelected: (value) async {
            if (value == 'comment') {
              final text = await _ask('Comentario', maxLength: 4000);
              if (mounted && text != null)
                await _save('$path/comentarios', 'POST', {'texto': text});
            } else if (value == 'edit') {
              final title = await _ask(
                'Editar título',
                initial: task['titulo'] as String,
              );
              if (mounted && title != null)
                await _save(path, 'PATCH', {'titulo': title});
            } else if (value == 'archive') {
              await _save(path, 'DELETE');
            } else {
              await _save('$path/estado', 'PATCH', {'estado_id': value});
            }
          },
          itemBuilder:
              (_) => [
                for (final state in options)
                  PopupMenuItem(
                    value: state['id'] as String,
                    child: Text('Mover a ${state['nombre']}'),
                  ),
                const PopupMenuItem(value: 'comment', child: Text('Comentar')),
                if (admin)
                  const PopupMenuItem(
                    value: 'edit',
                    child: Text('Editar título'),
                  ),
                if (admin && current['tipo'] != 'ARCHIVED')
                  const PopupMenuItem(
                    value: 'archive',
                    child: Text('Archivar'),
                  ),
              ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AuthProvider>().rolEmpresa == 'ADMIN_EMPRESA';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tablero Kanban'),
        actions: [
          IconButton(
            tooltip: 'Actualizar tablero',
            onPressed: saving ? null : _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder(
        future: data,
        builder: (context, snapshot) {
          if (snapshot.hasError)
            return Center(
              child: Text('No se pudo cargar el tablero. ${snapshot.error}'),
            );
          if (!snapshot.hasData ||
              snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final result = snapshot.data!;
          final states = (result.board['estados'] as List).cast<Json>();
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                result.board['nombre'] as String,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              for (final state in states) ...[
                const SizedBox(height: 16),
                Text(
                  state['nombre'] as String,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (final task in result.tasks.where(
                  (t) => t['estado_id'] == state['id'],
                ))
                  _task(task, state, states, admin),
              ],
            ],
          );
        },
      ),
      floatingActionButton:
          admin
              ? FloatingActionButton.extended(
                onPressed: saving ? null : _create,
                label: const Text('Nueva tarea'),
                icon: const Icon(Icons.add),
              )
              : null,
    );
  }
}
