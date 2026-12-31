import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:taskflow_front/core/api/taskflow_api.dart';
import 'package:taskflow_front/core/config/theme_config.dart';
import 'package:taskflow_front/core/cons/app_constants.dart';
import 'package:taskflow_front/core/navegación/app_router.dart';
import 'package:taskflow_front/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:taskflow_front/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:taskflow_front/features/auth/domain/usecases/auth_usecases.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';
import 'package:taskflow_front/features/dashboard/data/datasources/tablero_remote_datasource.dart';
import 'package:taskflow_front/features/dashboard/data/repositories/tablero_repository_impl.dart';
import 'package:taskflow_front/features/dashboard/domain/usecases/tablero_usecases.dart';
import 'package:taskflow_front/features/dashboard/presentación/providers/dashboard_provider.dart';

void main() => runApp(const TaskFlowApp());

class TaskFlowApp extends StatefulWidget {
  const TaskFlowApp({super.key, this.client});

  final http.Client? client;

  @override
  State<TaskFlowApp> createState() => _TaskFlowAppState();
}

class _TaskFlowAppState extends State<TaskFlowApp> {
  late final TaskFlowApi api;
  late final AuthProvider auth;
  late final GoRouter router;

  @override
  void initState() {
    super.initState();
    api = TaskFlowApi(
      widget.client ?? http.Client(),
      const FlutterSecureStorage(),
    );
    final repository = AuthRepositoryImpl(remote: AuthRemoteDataSource(api));
    auth = AuthProvider(
      api: api,
      login: LoginUseCase(repository),
      obtenerSesion: ObtenerSesionUseCase(repository),
      cerrarSesion: CerrarSesionUseCase(repository),
    );
    router = AppRouter.router(auth: auth);
    auth.cargarSesion();
  }

  @override
  void dispose() {
    router.dispose();
    auth.dispose();
    if (widget.client == null) api.client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remote = TableroRemoteDataSource(api);
    return MultiProvider(
      providers: [
        Provider.value(value: api),
        Provider.value(value: remote),
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider(
          create:
              (_) => DashboardProvider(
                listarTableros: ListarTablerosUseCase(
                  TableroRepositoryImpl(remote: remote, storage: api.storage),
                ),
              ),
        ),
      ],
      child: MaterialApp.router(
        title: AppConstants.appName,
        theme: ThemeConfig.light(),
        routerConfig: router,
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
