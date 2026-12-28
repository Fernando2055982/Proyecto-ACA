import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:taskflow_front/core/cons/roles.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';

class EmpresasPage extends StatelessWidget {
  const EmpresasPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final usuario = auth.usuario;
    final puedeCrear = usuario != null && Roles.puedeCrearEmpresa(usuario.rol);

    return Scaffold(
      appBar: AppBar(title: const Text('Empresas')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (puedeCrear) ...[
              ElevatedButton.icon(
                onPressed: () {
                  // abrir formulario de creación de empresa
                },
                icon: const Icon(Icons.add),
                label: const Text('Crear empresa'),
              ),
              const SizedBox(height: 16),
            ],
            Expanded(
              child: Center(
                child: Text(
                  puedeCrear
                      ? 'Aquí se listan las empresas (solo super admin las crea)'
                      : 'No tienes permisos para gestionar empresas',
                  style: const TextStyle(color: Color(0xFF94A3B8)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
