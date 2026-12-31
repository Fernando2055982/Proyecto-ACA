import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:taskflow_front/core/config/app_config.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';
import 'package:taskflow_front/features/dashboard/data/datasources/tablero_remote_datasource.dart';

class NotificacionesPage extends StatefulWidget {
  const NotificacionesPage({super.key});

  @override
  State<NotificacionesPage> createState() => _NotificacionesPageState();
}

class _NotificacionesPageState extends State<NotificacionesPage> {
  List<Map<String, dynamic>> _notificaciones = [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<String?> _token() async {
    final storage = const FlutterSecureStorage();
    return storage.read(key: 'auth_token');
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final token = await _token();
      final headers = <String, String>{
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };
      if (EmpresaContext.empresaId != null) {
        headers['X-Empresa-Id'] = EmpresaContext.empresaId!;
      }
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/notificaciones'),
        headers: headers,
      ).timeout(AppConfig.requestTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final data = body['data'] as Map<String, dynamic>;
        final items = data['data'] as List<dynamic>? ?? [];
        setState(() {
          _notificaciones = items.cast<Map<String, dynamic>>();
          _cargando = false;
        });
      } else {
        setState(() {
          _error = 'Error ${response.statusCode}';
          _cargando = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  IconData _iconForTipo(String tipo) {
    switch (tipo) {
      case 'TAREA_ASIGNADA':
        return Icons.assignment_ind;
      case 'TAREA_MOVIDA':
        return Icons.move_to_inbox;
      case 'TAREA_PAUSADA_AUTO':
        return Icons.pause_circle;
      case 'TAREA_AVISO_PAUSA_AUTO':
        return Icons.warning;
      default:
        return Icons.notifications;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificaciones'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _cargar)],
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
              : _notificaciones.isEmpty
                  ? const Center(child: Text('No hay notificaciones', style: TextStyle(color: Color(0xFF94A3B8))))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _notificaciones.length,
                      itemBuilder: (_, i) {
                        final n = _notificaciones[i];
                        return Card(
                          color: const Color(0xFF1E293B),
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: Icon(_iconForTipo(n['tipo_notificacion'] ?? ''), color: const Color(0xFF2563EB)),
                            title: Text(n['mensaje'] ?? '', style: const TextStyle(color: Colors.white)),
                            subtitle: Text(
                              n['tipo_notificacion'] ?? '',
                              style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
