import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:taskflow_front/core/config/app_config.dart';
import 'package:taskflow_front/core/cons/roles.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';
import 'package:taskflow_front/features/dashboard/data/datasources/tablero_remote_datasource.dart';

class EmpresasPage extends StatefulWidget {
  const EmpresasPage({super.key});

  @override
  State<EmpresasPage> createState() => _EmpresasPageState();
}

class _EmpresasPageState extends State<EmpresasPage> {
  List<Map<String, dynamic>> _empresas = [];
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
      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/empresas'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      ).timeout(AppConfig.requestTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final data = body['data'] as Map<String, dynamic>;
        final items = data['data'] as List<dynamic>? ?? [];
        setState(() {
          _empresas = items.cast<Map<String, dynamic>>();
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

  Future<void> _crearEmpresa() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nueva empresa'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Nombre'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Crear')),
        ],
      ),
    );

    if (result == null || result.trim().isEmpty) return;

    try {
      final token = await _token();
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/empresas'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'nombre': result.trim()}),
      ).timeout(AppConfig.requestTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        _cargar();
      } else {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(body['message'] ?? 'Error al crear empresa')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  Future<void> _editarEmpresa(String id, String nombreActual) async {
    final controller = TextEditingController(text: nombreActual);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar empresa'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Nombre'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Guardar')),
        ],
      ),
    );

    if (result == null || result.trim().isEmpty) return;

    try {
      final token = await _token();
      final response = await http.patch(
        Uri.parse('${AppConfig.apiBaseUrl}/empresas/$id'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'nombre': result.trim()}),
      ).timeout(AppConfig.requestTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        _cargar();
      } else {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(body['message'] ?? 'Error al editar empresa')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  Future<void> _toggleActivo(String id, bool activoActual) async {
    try {
      final token = await _token();
      final response = await http.patch(
        Uri.parse('${AppConfig.apiBaseUrl}/empresas/$id'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'activo': !activoActual}),
      ).timeout(AppConfig.requestTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        _cargar();
      } else {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(body['message'] ?? 'Error al cambiar estado')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  Future<void> _seleccionarEmpresa(String id) async {
    final auth = context.read<AuthProvider>();
    auth.setEmpresaId(id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Empresa seleccionada')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final usuario = auth.usuario;
    final empresaActiva = auth.empresaId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Empresas'),
        actions: [
          if (usuario != null && Roles.puedeCrearEmpresa(usuario.rol))
            IconButton(icon: const Icon(Icons.add), onPressed: _crearEmpresa),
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
              : _empresas.isEmpty
                  ? const Center(child: Text('No hay empresas', style: TextStyle(color: Color(0xFF94A3B8))))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _empresas.length,
                      itemBuilder: (_, i) {
                        final e = _empresas[i];
                        final id = e['id'] as String?;
                        final nombre = e['nombre'] ?? '';
                        final activo = e['activo'] == true;
                        final esActiva = id == empresaActiva;

                        return Card(
                          color: const Color(0xFF1E293B),
                          margin: const EdgeInsets.only(bottom: 10),
                          elevation: esActiva ? 4 : 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: esActiva ? const BorderSide(color: Color(0xFF2563EB), width: 2) : BorderSide.none,
                          ),
                          child: ListTile(
                            leading: Icon(
                              Icons.business,
                              color: esActiva ? const Color(0xFF2563EB) : const Color(0xFF2563EB),
                            ),
                            title: Text(
                              nombre,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: esActiva ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                            subtitle: Text(
                              '${activo ? 'Activa' : 'Inactiva'}  ·  $id',
                              style: TextStyle(
                                color: activo ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
                                fontSize: 11,
                              ),
                            ),
                            trailing: Wrap(
                              spacing: 8,
                              children: [
                                IconButton(
                                  icon: Icon(
                                    esActiva ? Icons.check_circle : Icons.radio_button_unchecked,
                                    color: esActiva ? const Color(0xFF22C55E) : const Color(0xFF94A3B8),
                                  ),
                                  onPressed: () => _seleccionarEmpresa(id!),
                                  tooltip: 'Seleccionar como empresa activa',
                                ),
                                if (usuario != null && Roles.puedeCrearEmpresa(usuario.rol))
                                  IconButton(
                                    icon: const Icon(Icons.edit, color: Color(0xFF3B82F6)),
                                    onPressed: () => _editarEmpresa(id!, nombre),
                                    tooltip: 'Editar nombre',
                                  ),
                                if (usuario != null && Roles.puedeCrearEmpresa(usuario.rol))
                                  IconButton(
                                    icon: Icon(
                                      activo ? Icons.block : Icons.check_circle,
                                      color: activo ? const Color(0xFFEF4444) : const Color(0xFF22C55E),
                                    ),
                                    onPressed: () => _toggleActivo(id!, activo),
                                    tooltip: activo ? 'Desactivar empresa' : 'Activar empresa',
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
