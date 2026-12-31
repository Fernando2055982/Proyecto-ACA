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
import 'package:taskflow_front/features/dashboard/domain/usecases/tablero_usecases.dart' as tablero_usecases;
import 'package:taskflow_front/features/dashboard/presentación/providers/dashboard_provider.dart';
import 'package:taskflow_front/features/dashboard/presentación/pages/dashboard_page.dart';
import 'package:taskflow_front/features/dashboard/presentación/pages/home_page.dart';
import 'package:taskflow_front/features/tablero/presentación/pages/tablero_page.dart';
import 'package:taskflow_front/features/tareas/data/datasources/tarea_remote_datasource.dart';
import 'package:taskflow_front/features/tareas/data/repositories/tarea_repository_impl.dart';
import 'package:taskflow_front/features/tareas/domain/usecases/tarea_usecases.dart';
import 'package:taskflow_front/features/tareas/presentación/providers/tarea_provider.dart';
import 'package:taskflow_front/features/tareas/presentación/pages/tarea_detalle_page.dart';
import 'package:taskflow_front/features/tablero/presentación/pages/crear_tablero_page.dart';
import 'package:taskflow_front/features/tablero/presentación/providers/tablero_provider.dart';
import 'package:taskflow_front/features/usuarios/presentación/providers/usuarios_provider.dart';
import 'package:taskflow_front/features/empresas/presentación/providers/empresas_provider.dart';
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
            return DashboardProvider(listarTableros: tablero_usecases.ListarTablerosUseCase(repo));
          },
          update: (_, auth, previous) => previous ??
              DashboardProvider(
                listarTableros: tablero_usecases.ListarTablerosUseCase(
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
          create: (_) {
            final storage = const FlutterSecureStorage();
            final remote = TareaRemoteDataSource(
              client: http.Client(),
              storage: storage,
            );
            final repo = TareaRepositoryImpl(remote: remote);
            return TareaProvider(
              listarTareas: ListarTareasUseCase(repo),
              crearTarea: CrearTareaUseCase(repo),
              cambiarEstado: CambiarEstadoTareaUseCase(repo),
              asignarTarea: AsignarTareaUseCase(repo),
              comentarTarea: ComentarTareaUseCase(repo),
              archivarTarea: ArchivarTareaUseCase(repo),
            );
          },
          update: (_, auth, previous) => previous ??
              TareaProvider(
                listarTareas: ListarTareasUseCase(
                  TareaRepositoryImpl(remote: TareaRemoteDataSource(client: http.Client(), storage: const FlutterSecureStorage())),
                ),
                crearTarea: CrearTareaUseCase(
                  TareaRepositoryImpl(remote: TareaRemoteDataSource(client: http.Client(), storage: const FlutterSecureStorage())),
                ),
                cambiarEstado: CambiarEstadoTareaUseCase(
                  TareaRepositoryImpl(remote: TareaRemoteDataSource(client: http.Client(), storage: const FlutterSecureStorage())),
                ),
                asignarTarea: AsignarTareaUseCase(
                  TareaRepositoryImpl(remote: TareaRemoteDataSource(client: http.Client(), storage: const FlutterSecureStorage())),
                ),
                comentarTarea: ComentarTareaUseCase(
                  TareaRepositoryImpl(remote: TareaRemoteDataSource(client: http.Client(), storage: const FlutterSecureStorage())),
                ),
                archivarTarea: ArchivarTareaUseCase(
                  TareaRepositoryImpl(remote: TareaRemoteDataSource(client: http.Client(), storage: const FlutterSecureStorage())),
                ),
              ),
        ),
        ChangeNotifierProvider<UsuariosProvider>(create: (_) => UsuariosProvider()),
        ChangeNotifierProvider<EmpresasProvider>(create: (_) => EmpresasProvider()),
        ChangeNotifierProvider<NotificacionesProvider>(create: (_) => NotificacionesProvider()),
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
