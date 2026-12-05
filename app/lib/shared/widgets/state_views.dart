import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/theme/app_theme.dart';
import '../ui/ui.dart';

/// Estado vacío útil: icono lineal de 28 px en gris, qué pasa (15/SemiBold),
/// qué hacer (14, gris) y, si aplica, una acción secundaria. Sin ilustraciones.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action});

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = context.text;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.x4, vertical: AppSpace.x5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 28, color: p.textTertiary),
          const SizedBox(height: AppSpace.x1_5),
          Text(title, style: text.titleSmall, textAlign: TextAlign.center),
          if (message != null) ...[
            const SizedBox(height: AppSpace.x0_5),
            Text(message!, style: text.bodyMedium?.copyWith(fontSize: 14, color: p.textSecondary), textAlign: TextAlign.center),
          ],
          if (action != null) ...[const SizedBox(height: AppSpace.x2), action!],
        ],
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Symbols.cloud_off,
      title: 'No se pudo cargar la ruta',
      message: message,
      action: AppButton.secondary(label: 'Reintentar', icon: Symbols.refresh, onPressed: onRetry, expand: false, compact: true),
    );
  }
}
