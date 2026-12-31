import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:taskflow_front/core/cons/app_constants.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';
import 'package:taskflow_front/features/dashboard/presentación/providers/dashboard_provider.dart';
import 'package:taskflow_front/features/dashboard/widgets/tablero_card.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && context.read<AuthProvider>().empresaId != null) {
        context.read<DashboardProvider>().cargar();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final boards = context.watch<DashboardProvider>();
    final companies = auth.usuario?.empresas ?? [];
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          if (auth.rolEmpresa == 'ADMIN_EMPRESA')
            IconButton(
              tooltip: 'Usuarios',
              icon: const Icon(Icons.people),
              onPressed: () => context.pushNamed('usuarios'),
            ),
          if (auth.empresaId != null)
            IconButton(
              tooltip: 'Notificaciones',
              icon: const Icon(Icons.notifications),
              onPressed: () => context.pushNamed('notificaciones'),
            ),
          IconButton(
            tooltip: 'Empresas',
            icon: const Icon(Icons.business),
            onPressed: () => context.pushNamed('empresas'),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: auth.cargando ? null : auth.logout,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (companies.isNotEmpty)
              DropdownButton<String>(
                hint: const Text('Selecciona una empresa'),
                value: auth.empresaId,
                items: [
                  for (final company in companies)
                    DropdownMenuItem(
                      value: company.id,
                      child: Text(company.nombre),
                    ),
                ],
                onChanged:
                    boards.cargando
                        ? null
                        : (id) {
                          auth.seleccionarEmpresa(id);
                          boards.cargar();
                        },
              ),
            const Text(
              'Mis tableros',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: switch ((auth.empresaId, boards.cargando, boards.error)) {
                (null, _, _) => Center(
                  child: Text(
                    companies.isEmpty
                        ? 'Consulta tus empresas desde el menú.'
                        : 'Selecciona una empresa para consultar sus tableros.',
                  ),
                ),
                (_, true, _) => const Center(
                  child: CircularProgressIndicator(),
                ),
                (_, _, final error?) => Center(
                  child: TextButton(
                    onPressed: boards.cargar,
                    child: Text(error),
                  ),
                ),
                _ =>
                  boards.tableros.isEmpty
                      ? const Center(child: Text('No hay tableros'))
                      : GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 380,
                              mainAxisExtent: 110,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                        itemCount: boards.tableros.length,
                        itemBuilder:
                            (_, i) => TableroCard(
                              tablero: boards.tableros[i],
                              onTap:
                                  () => context.pushNamed(
                                    'tablero',
                                    pathParameters: {
                                      'tableroId': boards.tableros[i].id,
                                    },
                                  ),
                            ),
                      ),
              },
            ),
          ],
        ),
      ),
    );
  }
}
