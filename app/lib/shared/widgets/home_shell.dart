import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/sync/sync_queue.dart';
import '../../core/theme/app_theme.dart';

/// Navegación inferior de tres secciones: Ruta · Escanear · Cuenta.
/// Superficie blanca con borde superior de 1 px, iconos lineales y etiquetas cortas;
/// la sección activa usa el acento en el icono, la etiqueta y un fondo sutil.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(queueCountsProvider).asData?.value.pending ?? 0;
    Widget withBadge(IconData icon) => Badge(isLabelVisible: pending > 0, label: Text('$pending'), child: Icon(icon));

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: context.palette.border))),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (i) => navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex),
          destinations: [
            const NavigationDestination(icon: Icon(Symbols.route), label: 'Ruta'),
            const NavigationDestination(icon: Icon(Symbols.qr_code_scanner), label: 'Escanear'),
            NavigationDestination(icon: withBadge(Symbols.person), label: 'Cuenta'),
          ],
        ),
      ),
    );
  }
}
