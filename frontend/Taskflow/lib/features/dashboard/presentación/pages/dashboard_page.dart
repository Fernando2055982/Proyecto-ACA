import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:taskflow_front/core/config/app_config.dart';
import 'package:taskflow_front/core/config/theme_config.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';
import 'package:taskflow_front/features/dashboard/data/datasources/tablero_remote_datasource.dart';
import 'package:taskflow_front/features/dashboard/presentación/providers/dashboard_provider.dart';
import 'package:taskflow_front/features/dashboard/widgets/tablero_card.dart';
import 'package:taskflow_front/features/tablero/presentación/pages/tablero_page.dart';
import 'package:taskflow_front/features/empresas/presentación/pages/empresas_page.dart';
import 'package:taskflow_front/features/usuarios/presentación/pages/usuarios_page.dart';
import 'package:taskflow_front/features/notificaciones/presentación/pages/notificaciones_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _selectedIndex = 0;

  Future<String?> _getToken() async {
    final storage = const FlutterSecureStorage();
    return storage.read(key: 'auth_token');
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = context.read<AuthProvider>();
      if (auth.isSuperAdmin && auth.empresas.isEmpty) {
        try {
          final token = await _getToken();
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
            auth.setEmpresas(items.cast<Map<String, dynamic>>());
          }
        } catch (_) {}
      }
      if (auth.empresaId != null) {
        EmpresaContext.empresaId = auth.empresaId;
      } else if (auth.empresas.isNotEmpty) {
        final firstId = auth.empresas.first['id'] as String?;
        auth.setEmpresaId(firstId);
        EmpresaContext.empresaId = firstId;
      }
      context.read<DashboardProvider>().cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    final pages = [
      _TablerosTab(),
      const EmpresasPage(),
      const UsuariosPage(),
      const NotificacionesPage(),
    ];

    return Scaffold(
      body: SafeArea(
        child: pages[_selectedIndex],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        backgroundColor: ThemeConfig.bgSurface,
        indicatorColor: ThemeConfig.primary.withValues(alpha: 0.2),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Tableros',
          ),
          const NavigationDestination(
            icon: Icon(Icons.business_outlined),
            selectedIcon: Icon(Icons.business),
            label: 'Empresas',
          ),
          const NavigationDestination(
            icon: Icon(Icons.people_outlined),
            selectedIcon: Icon(Icons.people),
            label: 'Usuarios',
          ),
          const NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            selectedIcon: Icon(Icons.notifications),
            label: 'Notif.',
          ),
        ],
      ),
    );
  }
}

class _TablerosTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Column(
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [ThemeConfig.primary, ThemeConfig.primaryDark],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    (auth.usuario?.nombre ?? 'U')[0].toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hola, ${auth.usuario?.nombre.split(' ').first ?? 'Usuario'}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      auth.usuario?.rol ?? '',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.logout_rounded),
                onPressed: () => auth.logout(),
                tooltip: 'Cerrar sesión',
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        // Section title
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Mis tableros',
                  style: Theme.of(context).textTheme.headlineMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${context.watch<DashboardProvider>().tableros.length} tableros',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Content
        Expanded(
          child: Consumer<DashboardProvider>(
            builder: (_, provider, __) {
              if (provider.cargando) {
                return const Center(child: CircularProgressIndicator());
              }
              if (provider.error != null) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: ThemeConfig.error),
                      const SizedBox(height: 16),
                      Text(provider.error!, style: const TextStyle(color: ThemeConfig.error)),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => provider.cargar(),
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                );
              }
              if (provider.tableros.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.dashboard_outlined, size: 64, color: ThemeConfig.textTertiary),
                      const SizedBox(height: 16),
                      Text('No hay tableros', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text('Crea uno para comenzar', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                );
              }
              return GridView.builder(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 1.4,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                ),
                itemCount: provider.tableros.length,
                itemBuilder: (_, i) => TableroCard(
                  tablero: provider.tableros[i],
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TableroPage(tableroId: provider.tableros[i].id),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
