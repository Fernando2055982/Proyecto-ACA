import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:taskflow_front/core/config/app_config.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';
import 'package:taskflow_front/features/dashboard/data/datasources/tablero_remote_datasource.dart';

class UsuariosPage extends StatefulWidget {
  const UsuariosPage({super.key});

  @override
  State<UsuariosPage> createState() => _UsuariosPageState();
}

class _UsuariosPageState extends State<UsuariosPage> {
  List<Map<String, dynamic>> _usuarios = [];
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
        Uri.parse('${AppConfig.apiBaseUrl}/usuarios'),
        headers: headers,
      ).timeout(AppConfig.requestTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final data = body['data'] as Map<String, dynamic>;
        final items = data['data'] as List<dynamic>? ?? [];
        setState(() {
          _usuarios = items.cast<Map<String, dynamic>>();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuarios'),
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
              : _usuarios.isEmpty
                  ? const Center(child: Text('No hay usuarios', style: TextStyle(color: Color(0xFF94A3B8))))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _usuarios.length,
                      itemBuilder: (_, i) {
                        final u = _usuarios[i];
                        return Card(
                          color: const Color(0xFF1E293B),
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: const Icon(Icons.person, color: Color(0xFF2563EB)),
                            title: Text(u['nombre'] ?? '', style: const TextStyle(color: Colors.white)),
                            subtitle: Text(
                              '${u['email'] ?? ''} · ${u['rol'] ?? ''}',
                              style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                            ),
                            trailing: Icon(
                              (u['activo'] == true) ? Icons.check_circle : Icons.cancel,
                              color: (u['activo'] == true) ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
