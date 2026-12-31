import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:taskflow_front/core/config/app_config.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';
import 'package:taskflow_front/features/dashboard/data/datasources/tablero_remote_datasource.dart';

class ReportesPage extends StatefulWidget {
  const ReportesPage({super.key});

  @override
  State<ReportesPage> createState() => _ReportesPageState();
}

class _ReportesPageState extends State<ReportesPage> {
  Map<String, dynamic>? _reportes;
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
        Uri.parse('${AppConfig.apiBaseUrl}/reportes'),
        headers: headers,
      ).timeout(AppConfig.requestTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        setState(() {
          _reportes = body['data'] as Map<String, dynamic>?;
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
      case 'CUSTOM':
        return const Color(0xFF8B5CF6);
      default:
        return const Color(0xFF64748B);
    }
  }

  String _labelForTipo(String tipo) {
    switch (tipo) {
      case 'TODO':
        return 'Pendiente';
      case 'DOING':
        return 'En progreso';
      case 'PAUSED':
        return 'Pausada';
      case 'DONE':
        return 'Completada';
      case 'ARCHIVED':
        return 'Archivada';
      case 'CUSTOM':
        return 'Personalizada';
      default:
        return tipo;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final empresaId = EmpresaContext.empresaId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reportes y estadísticas'),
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
              : empresaId == null
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.business, size: 64, color: Color(0xFF94A3B8)),
                          SizedBox(height: 16),
                          Text('Selecciona una empresa primero', style: TextStyle(color: Color(0xFF94A3B8))),
                          Text('Ve a Empresas y selecciona una como activa', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                        ],
                      ),
                    )
                  : _reportes == null
                      ? const Center(child: Text('Sin datos', style: TextStyle(color: Color(0xFF94A3B8))))
                      : _buildReportes(context, auth),
    );
  }

  Widget _buildReportes(BuildContext context, AuthProvider auth) {
    final porEstadoRaw = _reportes!['por_estado'];
    final porEstado = (porEstadoRaw is Map<String, dynamic>) ? porEstadoRaw : <String, dynamic>{};
    final atrasadas = _reportes!['atrasadas'] as int? ?? 0;
    final total = porEstado.values.fold<int>(0, (sum, v) => sum + (v as int));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Resumen
          Card(
            color: const Color(0xFF1E293B),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Text('$total', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
                      const Text('Total tareas', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                    ],
                  ),
                  Column(
                    children: [
                      Text('$atrasadas', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFFEF4444))),
                      const Text('Atrasadas', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Por estado', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 12),
          ...porEstado.entries.map((entry) {
            final tipo = entry.key;
            final count = entry.value as int;
            final color = _colorForTipo(tipo);
            final label = _labelForTipo(tipo);
            final porcentaje = total > 0 ? (count / total * 100).round() : 0;

            return Card(
              color: const Color(0xFF1E293B),
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label, style: const TextStyle(color: Colors.white)),
                          const SizedBox(height: 4),
                          LinearProgressIndicator(
                            value: total > 0 ? count / total : 0,
                            backgroundColor: const Color(0xFF0F172A),
                            valueColor: AlwaysStoppedAnimation(color),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text('$count', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    Text('$porcentaje%', style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
