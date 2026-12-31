import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:taskflow_front/core/config/app_config.dart';
import 'package:taskflow_front/core/cons/roles.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';
import 'package:taskflow_front/features/dashboard/data/datasources/tablero_remote_datasource.dart';

class UsuariosPage extends StatefulWidget {
  const UsuariosPage({super.key});

  @override
  State<UsuariosPage> createState() => _UsuariosPageState();
}

class _UsuariosPageState extends State<UsuariosPage> {
  List<Map<String, dynamic>> _empresas = [];
  List<Map<String, dynamic>> _usuarios = [];
  bool _cargando = true;
  bool _cargandoEmpresas = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarEmpresas();
    _cargar();
  }

  Future<String?> _token() async {
    final storage = const FlutterSecureStorage();
    return storage.read(key: 'auth_token');
  }

  Future<void> _cargarEmpresas() async {
    setState(() {
      _cargandoEmpresas = true;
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
          _cargandoEmpresas = false;
        });
      } else {
        setState(() {
          _cargandoEmpresas = false;
        });
      }
    } catch (_) {
      setState(() {
        _cargandoEmpresas = false;
      });
    }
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

  Future<void> _seleccionarEmpresa(String? id) async {
    if (id == null) return;
    final auth = context.read<AuthProvider>();
    auth.setEmpresaId(id);
    EmpresaContext.empresaId = id;
    _cargar();
  }

  Future<void> _crearUsuario() async {
    if (EmpresaContext.empresaId == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selecciona una empresa primero')),
        );
      }
      return;
    }
    final nombreCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    String rolSeleccionado = 'COLABORADOR';
    final esSuper = Roles.esSuperAdmin(context.read<AuthProvider>().usuario?.rol ?? '');

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Nuevo usuario'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nombreCtrl,
                  decoration: const InputDecoration(labelText: 'Nombre completo'),
                  autofocus: true,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'Correo electrónico'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passwordCtrl,
                  decoration: const InputDecoration(labelText: 'Contraseña (mín. 12 caracteres)'),
                  obscureText: true,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: rolSeleccionado,
                  decoration: const InputDecoration(labelText: 'Rol'),
                  items: [
                    if (esSuper)
                      const DropdownMenuItem(value: 'ADMIN_EMPRESA', child: Text('Administrador de empresa')),
                    const DropdownMenuItem(value: 'COLABORADOR', child: Text('Colaborador')),
                  ],
                  onChanged: (v) => setState(() => rolSeleccionado = v!),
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

    if (nombreCtrl.text.trim().isEmpty || emailCtrl.text.trim().isEmpty || passwordCtrl.text.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Todos los campos son obligatorios')),
        );
      }
      return;
    }

    try {
      final token = await _token();
      final headers = <String, String>{
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
        'X-Empresa-Id': EmpresaContext.empresaId!,
      };
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/usuarios'),
        headers: headers,
        body: jsonEncode({
          'nombre': nombreCtrl.text.trim(),
          'email': emailCtrl.text.trim(),
          'password': passwordCtrl.text.trim(),
          'rol': rolSeleccionado,
        }),
      ).timeout(AppConfig.requestTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        _cargar();
      } else {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(body['message'] ?? 'Error al crear usuario')),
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

  Future<void> _cambiarRol(String usuarioId, String rolActual) async {
    final nuevoRol = rolActual == 'ADMIN_EMPRESA' ? 'COLABORADOR' : 'ADMIN_EMPRESA';
    try {
      final token = await _token();
      final headers = <String, String>{
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
        'X-Empresa-Id': EmpresaContext.empresaId!,
      };
      final response = await http.patch(
        Uri.parse('${AppConfig.apiBaseUrl}/usuarios/$usuarioId'),
        headers: headers,
        body: jsonEncode({'rol': nuevoRol, 'activo': true}),
      ).timeout(AppConfig.requestTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        _cargar();
      } else {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(body['message'] ?? 'Error al cambiar rol')),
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

  Future<void> _toggleActivo(String usuarioId, bool activoActual) async {
    try {
      final token = await _token();
      final headers = <String, String>{
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
        'X-Empresa-Id': EmpresaContext.empresaId!,
      };
      final response = await http.patch(
        Uri.parse('${AppConfig.apiBaseUrl}/usuarios/$usuarioId'),
        headers: headers,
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

  Future<void> _editarUsuario(String usuarioId, String nombreActual, String emailActual) async {
    final nombreCtrl = TextEditingController(text: nombreActual);
    final emailCtrl = TextEditingController(text: emailActual);
    final passwordCtrl = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar usuario'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nombreCtrl,
                decoration: const InputDecoration(labelText: 'Nombre completo'),
                autofocus: true,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Correo electrónico'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passwordCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nueva contraseña (mín. 12 caracteres, dejar vacío para no cambiar)',
                ),
                obscureText: true,
              ),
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

    if (nombreCtrl.text.trim().isEmpty || emailCtrl.text.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Todos los campos son obligatorios')),
        );
      }
      return;
    }

    try {
      final token = await _token();
      final headers = <String, String>{
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
        'X-Empresa-Id': EmpresaContext.empresaId!,
      };
      final body = <String, dynamic>{
        'nombre': nombreCtrl.text.trim(),
        'email': emailCtrl.text.trim(),
      };
      if (passwordCtrl.text.trim().isNotEmpty) {
        body['password'] = passwordCtrl.text.trim();
      }
      final response = await http.patch(
        Uri.parse('${AppConfig.apiBaseUrl}/usuarios/$usuarioId'),
        headers: headers,
        body: jsonEncode(body),
      ).timeout(AppConfig.requestTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        _cargar();
      } else {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(body['message'] ?? 'Error al editar usuario')),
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

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final usuario = auth.usuario;
    final puedeGestionar = usuario != null && (Roles.esAdmin(usuario.rol) || Roles.esSuperAdmin(usuario.rol));
    final empresaId = EmpresaContext.empresaId;
    final empresaSeleccionada = _empresas.firstWhere(
      (e) => e['id'] == empresaId,
      orElse: () => <String, dynamic>{},
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuarios'),
        actions: [
          if (puedeGestionar) IconButton(icon: const Icon(Icons.refresh), onPressed: _cargar),
        ],
        bottom: empresaId == null && _empresas.isNotEmpty
            ? PreferredSize(
                preferredSize: const Size.fromHeight(56),
                child: Container(
                  color: const Color(0xFF0F172A),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: [
                      const Text('Empresa: ', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: empresaId,
                          underline: const SizedBox.shrink(),
                          items: _empresas.map((e) {
                            return DropdownMenuItem<String>(
                              value: e['id'] as String?,
                              child: Text(e['nombre'] as String? ?? ''),
                            );
                          }).toList(),
                          onChanged: _seleccionarEmpresa,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : null,
      ),
      floatingActionButton: puedeGestionar && empresaId != null
          ? FloatingActionButton.extended(
              onPressed: _crearUsuario,
              label: const Text('Nuevo usuario'),
              icon: const Icon(Icons.person_add),
            )
          : null,
      body: _cargandoEmpresas
          ? const Center(child: CircularProgressIndicator())
          : _empresas.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.business, size: 64, color: Color(0xFF94A3B8)),
                      SizedBox(height: 16),
                      Text('No hay empresas disponibles', style: TextStyle(color: Color(0xFF94A3B8))),
                    ],
                  ),
                )
              : empresaId == null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.business, size: 64, color: Color(0xFF94A3B8)),
                          SizedBox(height: 16),
                          Text('Selecciona una empresa', style: TextStyle(color: Color(0xFF94A3B8))),
                          Text('Elige una empresa para crear y gestionar sus usuarios', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                        ],
                      ),
                    )
                  : _cargando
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
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text('Empresa: ${empresaSeleccionada['nombre'] ?? ''}', style: const TextStyle(color: Colors.white, fontSize: 16)),
                                      const SizedBox(height: 8),
                                      const Text('No hay usuarios', style: TextStyle(color: Color(0xFF94A3B8))),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: _usuarios.length,
                                  itemBuilder: (_, i) {
                                    final u = _usuarios[i];
                                    final id = u['id'] as String?;
                                    final nombre = u['nombre'] ?? '';
                                    final email = u['email'] ?? '';
                                    final rol = u['rol'] ?? '';
                                    final activo = u['activo'] == true;

                                    return Card(
                                      color: const Color(0xFF1E293B),
                                      margin: const EdgeInsets.only(bottom: 10),
                                      child: ListTile(
                                        leading: const Icon(Icons.person, color: Color(0xFF2563EB)),
                                        title: Text(nombre, style: const TextStyle(color: Colors.white)),
                                        subtitle: Text(
                                          '$email · $rol',
                                          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                                        ),
                                        trailing: Wrap(
                                          spacing: 8,
                                          children: [
                                            Icon(
                                              activo ? Icons.check_circle : Icons.cancel,
                                              color: activo ? const Color(0xFF22C55E) : const Color(0xFFEF4444),
                                              size: 20,
                                            ),
                                            const SizedBox(width: 4),
                                            if (puedeGestionar)
                                              IconButton(
                                                icon: const Icon(Icons.edit, color: Color(0xFF3B82F6)),
                                                onPressed: () => _editarUsuario(id!, nombre, email),
                                                tooltip: 'Editar nombre y email',
                                              ),
                                            if (puedeGestionar)
                                              IconButton(
                                                icon: Icon(
                                                  rol == 'ADMIN_EMPRESA' ? Icons.admin_panel_settings : Icons.person_outline,
                                                  color: const Color(0xFF3B82F6),
                                                ),
                                                onPressed: () => _cambiarRol(id!, rol),
                                                tooltip: 'Cambiar rol',
                                              ),
                                            if (puedeGestionar)
                                              IconButton(
                                                icon: Icon(
                                                  activo ? Icons.block : Icons.check_circle,
                                                  color: activo ? const Color(0xFFEF4444) : const Color(0xFF22C55E),
                                                ),
                                                onPressed: () => _toggleActivo(id!, activo),
                                                tooltip: activo ? 'Desactivar' : 'Activar',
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
