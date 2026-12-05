import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/sync/sync_service.dart';
import '../core/theme/app_theme.dart' show AppTheme, AppThemeX;
import '../core/theme/theme_mode_controller.dart';
import 'router.dart';

class RoutePulseApp extends ConsumerWidget {
  const RoutePulseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // La sincronización en segundo plano vive mientras viva la app.
    ref.watch(syncServiceProvider);
    return MaterialApp.router(
      title: 'RoutePulse Pro',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
      locale: const Locale('es', 'PE'),
      supportedLocales: const [Locale('es', 'PE'), Locale('es'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: kIsWeb ? (context, child) => _PhoneFrame(child: child!) : null,
    );
  }
}

/// En el navegador de una laptop la app se ve con el ancho de un teléfono, centrada,
/// en vez de estirarse a toda la pantalla. En un teléfono (navegador angosto) ocupa todo.
class _PhoneFrame extends StatelessWidget {
  const _PhoneFrame({required this.child});

  final Widget child;
  static const _maxWidth = 440.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width <= _maxWidth) return child;
    final p = context.palette;
    // Alrededor, el gris del borde; el "teléfono" se separa con líneas de 1 px, sin sombra.
    return ColoredBox(
      color: p.surfaceSubtle,
      child: Center(
        child: Container(
          width: _maxWidth,
          decoration: BoxDecoration(border: Border.symmetric(vertical: BorderSide(color: p.border))),
          child: MediaQuery(
            data: media.copyWith(size: Size(_maxWidth, media.size.height)),
            child: child,
          ),
        ),
      ),
    );
  }
}
