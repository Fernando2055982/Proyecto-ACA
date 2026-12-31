import 'package:go_router/go_router.dart';
import 'package:taskflow_front/core/cons/app_constants.dart';
import 'package:taskflow_front/features/auth/presentación/pages/login_page.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';
import 'package:taskflow_front/features/dashboard/presentación/pages/dashboard_page.dart';
import 'package:taskflow_front/features/dashboard/presentación/pages/home_page.dart';
import 'package:taskflow_front/features/tablero/presentación/pages/tablero_page.dart';
import 'package:taskflow_front/features/usuarios/presentación/pages/usuarios_page.dart';
import 'package:taskflow_front/features/empresas/presentación/pages/empresas_page.dart';
import 'package:taskflow_front/features/notificaciones/presentación/pages/notificaciones_page.dart';

class AppRouter {
  AppRouter._();

  static GoRouter router({required AuthProvider auth}) {
    return GoRouter(
      refreshListenable: auth,
      initialLocation: AppConstants.routeInitial,
      redirect: (context, state) {
        final loggingIn = state.matchedLocation == AppConstants.routeLogin;
        if (!loggingIn && !auth.isAuthenticated) {
          return AppConstants.routeLogin;
        }
        if (loggingIn && auth.isAuthenticated) {
          return AppConstants.routeDashboard;
        }
        return null;
      },
      routes: [
        GoRoute(
          path: AppConstants.routeLogin,
          name: 'login',
          builder: (context, state) => const LoginPage(),
        ),
        GoRoute(
          path: AppConstants.routeDashboard,
          name: 'dashboard',
          builder: (context, state) => const DashboardPage(),
        ),
        GoRoute(
          path: AppConstants.routeHome,
          name: 'home',
          builder: (context, state) => const HomePage(),
        ),
        GoRoute(
          path: AppConstants.routeDashboard + '/:tableroId',
          name: 'tablero',
          builder:
              (context, state) =>
                  TableroPage(tableroId: state.pathParameters['tableroId']!),
        ),
        GoRoute(
          path: '/usuarios',
          name: 'usuarios',
          builder: (context, state) => const UsuariosPage(),
        ),
        GoRoute(
          path: '/empresas',
          name: 'empresas',
          builder: (context, state) => const EmpresasPage(),
        ),
        GoRoute(
          path: '/notificaciones',
          name: 'notificaciones',
          builder: (context, state) => const NotificacionesPage(),
        ),
      ],
    );
  }
}
