import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:taskflow_front/core/config/app_config.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';
import 'package:taskflow_front/features/dashboard/data/datasources/tablero_remote_datasource.dart';

class CrearTableroPage extends StatefulWidget {
  const CrearTableroPage({super.key});

  @override
  State<CrearTableroPage> createState() => _CrearTableroPageState();
}

class _CrearTableroPageState extends State<CrearTableroPage> {
  final _nombreCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  bool _cargando = false;
  String? _error;

  Future<String?> _token() async {
    final storage = const FlutterSecureStorage();
    return storage.read(key: 'auth_token');
  }

  Future<void> _crearTablero() async {
    if (_nombreCtrl.text.trim().isEmpty) {
      setState(() => _error = 'El nombre es obligatorio');
      return;
    }
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final token = await _token();
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/tableros'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          if (EmpresaContext.empresaId != null) 'X-Empresa-Id': EmpresaContext.empresaId!,
        },
        body: jsonEncode({
          'nombre': _nombreCtrl.text.trim(),
          'descripcion': _descCtrl.text.trim(),
        }),
      ).timeout(AppConfig.requestTimeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (mounted) Navigator.pop(context, true);
      } else {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        setState(() {
          _error = body['message'] ?? 'Error al crear tablero';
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
      appBar: AppBar(title: const Text('Nuevo tablero')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nombreCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Nombre del tablero',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Descripción',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Color(0xFFEF4444))),
            if (_cargando)
              const Center(child: CircularProgressIndicator())
            else
              ElevatedButton(
                onPressed: _crearTablero,
                child: const Text('Crear tablero'),
              ),
          ],
        ),
      ),
    );
  }
}
