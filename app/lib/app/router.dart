import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/presentation/controllers/auth_controller.dart';
import '../features/auth/presentation/pages/account_page.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/splash_page.dart';
import '../features/deliveries/presentation/pages/dashboard_page.dart';
import '../features/deliveries/presentation/pages/delivery_detail_page.dart';
import '../features/scanner/presentation/pages/scanner_page.dart';
import '../shared/widgets/home_shell.dart';

/// Avisa al router cada vez que cambia la sesión, para que redirija solo.
class _AuthListenable extends ChangeNotifier {
  _AuthListenable(Ref ref) {
    ref.listen<AuthState>(authControllerProvider, (prev, next) {
      if (prev?.status != next.status) notifyListeners();
    });
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthListenable(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final status = ref.read(authControllerProvider).status;
      final at = state.matchedLocation;
      if (status == AuthStatus.checking) return at == '/splash' ? null : '/splash';
      final signedIn = status == AuthStatus.signedIn;
      if (!signedIn) return at == '/login' ? null : '/login';
      if (at == '/login' || at == '/splash') return '/ruta';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashPage()),
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/ruta', builder: (context, state) => const DashboardPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/escanear', builder: (context, state) => const ScannerPage())]),
          StatefulShellBranch(routes: [GoRoute(path: '/cuenta', builder: (context, state) => const AccountPage())]),
        ],
      ),
      GoRoute(
        path: '/entrega/:id',
        builder: (context, state) => DeliveryDetailPage(deliveryId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/verificar', builder: (context, state) => const ScannerPage(verifyMode: true)),
    ],
  );
});
