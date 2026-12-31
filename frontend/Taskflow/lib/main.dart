import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:taskflow_front/core/cons/app_constants.dart';
import 'package:taskflow_front/core/config/theme_config.dart';
import 'package:taskflow_front/core/navegación/app_router.dart';
import 'package:taskflow_front/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:taskflow_front/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:taskflow_front/features/auth/domain/usecases/auth_usecases.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';
import 'package:taskflow_front/features/dashboard/data/datasources/tablero_remote_datasource.dart';
import 'package:taskflow_front/features/dashboard/data/repositories/tablero_repository_impl.dart';
import 'package:taskflow_front/features/dashboard/domain/usecases/tablero_usecases.dart';
import 'package:taskflow_front/features/dashboard/presentación/providers/dashboard_provider.dart';
import 'package:taskflow_front/features/dashboard/presentación/pages/dashboard_page.dart';
import 'package:taskflow_front/features/dashboard/presentación/pages/home_page.dart';
import 'package:taskflow_front/features/tablero/presentación/pages/tablero_page.dart';
import 'package:taskflow_front/features/tablero/presentación/providers/tablero_provider.dart';
import 'package:taskflow_front/features/tareas/presentación/providers/tarea_provider.dart';
import 'package:taskflow_front/features/usuarios/presentación/pages/usuarios_page.dart';
import 'package:taskflow_front/features/usuarios/presentación/providers/usuarios_provider.dart';
import 'package:taskflow_front/features/empresas/presentación/pages/empresas_page.dart';
import 'package:taskflow_front/features/empresas/presentación/providers/empresas_provider.dart';
import 'package:taskflow_front/features/notificaciones/presentación/pages/notificaciones_page.dart';
import 'package:taskflow_front/features/notificaciones/presentación/providers/notificaciones_provider.dart';

void main() {
  runApp(const TaskFlowApp());
}

class TaskFlowApp extends StatelessWidget {
  const TaskFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) {
          final client = http.Client();
          final storage = const FlutterSecureStorage();
          final remote = AuthRemoteDataSource(
            client: client,
            storage: storage,
          );
          final repository = AuthRepositoryImpl(
            remote: remote,
            storage: storage,
          );
          final login = LoginUseCase(repository);
          final sesion = ObtenerSesionUseCase(repository);
          final logout = CerrarSesionUseCase(repository);
          return AuthProvider(
            login: login,
            obtenerSesion: sesion,
            cerrarSesion: logout,
          );
        }),
        ChangeNotifierProxyProvider<AuthProvider, DashboardProvider>(
          create: (_) {
            final storage = const FlutterSecureStorage();
            final remote = TableroRemoteDataSource(
              client: http.Client(),
              storage: storage,
            );
            final repo = TableroRepositoryImpl(remote: remote, storage: storage);
            return DashboardProvider(listarTableros: ListarTablerosUseCase(repo));
          },
          update: (_, auth, previous) => previous ??
              DashboardProvider(
                listarTableros: ListarTablerosUseCase(
                  TableroRepositoryImpl(
                    remote: TableroRemoteDataSource(
                      client: http.Client(),
                      storage: const FlutterSecureStorage(),
                    ),
                    storage: const FlutterSecureStorage(),
                  ),
                ),
              ),
        ),
        ChangeNotifierProxyProvider<AuthProvider, TableroProvider>(
          create: (_) => TableroProvider(),
          update: (_, auth, previous) => previous ?? TableroProvider(),
        ),
        ChangeNotifierProxyProvider<AuthProvider, TareaProvider>(
          create: (_) => TareaProvider(),
          update: (_, auth, previous) => previous ?? TareaProvider(),
        ),
        ChangeNotifierProxyProvider<AuthProvider, UsuariosProvider>(
          create: (_) => UsuariosProvider(),
          update: (_, auth, previous) => previous ?? UsuariosProvider(),
        ),
        ChangeNotifierProxyProvider<AuthProvider, EmpresasProvider>(
          create: (_) => EmpresasProvider(),
          update: (_, auth, previous) => previous ?? EmpresasProvider(),
        ),
        ChangeNotifierProxyProvider<AuthProvider, NotificacionesProvider>(
          create: (_) => NotificacionesProvider(),
          update: (_, auth, previous) => previous ?? NotificacionesProvider(),
        ),
      ],
      child: Consumer<AuthProvider>(
        builder: (context, authProvider, child) {
          return MaterialApp.router(
            title: AppConstants.appName,
            theme: ThemeConfig.light(),
            routerConfig: AppRouter.router(
              isAuthenticated: authProvider.isAuthenticated,
            ),
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }
}
